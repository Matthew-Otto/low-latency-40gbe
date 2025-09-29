// IEEE 802.3-2022 82.2.8
// 40GBASE-R lane synchronization and reorderer
// delays blocks on each lane to align markers
// and reorders lanes based on marker data

// Reordering capability inserts potentially unecessary 
// logic into the critical path, so it is disabled by default

module lane_deskew #(
  parameter REORDER_ENABLE=0
)(
  input  logic        clk,
  input  logic        reset,
  input  logic [65:0] skewed_data [3:0],
  input  logic [3:0]  marker_detect,
  input  logic [1:0]  marker_idx [3:0],
  output logic [65:0] deskewed_data [3:0],
  output logic        marker,
  output logic        align_val,
  output logic        order_val
);

  localparam LANE_CNT = 4;
  localparam BUFFER_LEN = 10;
  localparam IDX_WIDTH = $clog2(BUFFER_LEN);
  genvar k;

  logic [65:0]          delay_data [3:0];
  logic [65:0]          shift_buffer [3:0][BUFFER_LEN:0];
  logic [IDX_WIDTH-1:0] tap_idx [3:0];
  logic [IDX_WIDTH-1:0] delay_cnt [3:0];
  logic                 all_markers_seen;
  logic [3:0]           marker_seen;
  logic [3:0]           delay_lane;

  logic [3:0]           order_known;
  logic [1:0]           reorder_idx [3:0];

  assign marker = all_markers_seen;

  ///////////////////////////////////////////
  //// deskew logic /////////////////////////
  ///////////////////////////////////////////

  assign all_markers_seen = &marker_seen;
  generate
  for (k = 0; k < LANE_CNT; k++) begin
    assign marker_seen[k] = marker_detect[k] || delay_lane[k];

    always_ff @(posedge clk, posedge reset) begin
      if (reset || all_markers_seen)
        delay_lane[k] <= 0;
      else if (marker_detect[k])
        delay_lane[k] <= 1;
      
      if (reset || all_markers_seen)
        delay_cnt[k] <= 0;
      else if (marker_detect[k] || delay_lane[k])
        delay_cnt[k] <= delay_cnt[k] + 1;
      
      if (reset)
        tap_idx[k] <= 0;
      else if (all_markers_seen)
        tap_idx[k] <= delay_cnt[k];
    end
  end
  endgenerate

  // delay buffer
  generate
  for (k = 0; k < LANE_CNT; k++) begin
    assign shift_buffer[k][0] = skewed_data[k];

    always_ff @(posedge clk)
      for (int i = 0; i < BUFFER_LEN; i++)
        shift_buffer[k][i+1] <= shift_buffer[k][i];
  end
  endgenerate

  // delay tap
  generate
  for (k = 0; k < LANE_CNT; k++) begin
    assign delay_data[k] = shift_buffer[k][tap_idx[k]];
  end
  endgenerate

  assign align_val = |marker_seen && ~all_markers_seen;

  ///////////////////////////////////////////
  //// reorder logic ////////////////////////
  ///////////////////////////////////////////

  generate
  for (k = 0; k < LANE_CNT; k++) begin
    always_ff @(posedge clk, posedge reset) begin
      if (reset) begin
        order_known[k] <= 0;
        reorder_idx[k] <= k;
      end else begin
        if (marker_detect[k]) begin
          order_known[k] <= 1;
          reorder_idx[k] <= marker_idx[k];
        end
      end
    end
  end
  endgenerate


  always_ff @(posedge clk, posedge reset) begin
    if (reset) begin
      order_known <= 0;
      for (int i = 0; i < LANE_CNT; i++)
        reorder_idx[i] <= i;
    end else begin
      for (int i = 0; i < LANE_CNT; i++) begin
        if (marker_detect[i]) begin
          order_known[i] <= 1;
          reorder_idx[i] <= marker_idx[i];
        end
      end
    end
  end

  generate
  if (REORDER_ENABLE) begin : reorder
    assign order_val = &order_known;
    for (k = 0; k < LANE_CNT; k++)
      assign deskewed_data[k] = delay_data[reorder_idx[k]];
    
  end else begin : no_reorder
    logic [3:0] standard_order;
    for (k = 0; k < LANE_CNT; k++)
      assign standard_order[k] = reorder_idx[k] == k;
    assign order_val = &order_known && &standard_order;
    for (k = 0; k < LANE_CNT; k++)
      assign deskewed_data[k] = delay_data[k];
  end
  endgenerate

endmodule : lane_deskew
