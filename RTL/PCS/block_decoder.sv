// IEEE 802.3-2022 82.2.3.3
// 64B/66B block decoder
// translates bytes from 40/100GBASE-R code blocks to MAC bytes


// first byte of first data block should be control (valid_bytes = 0xFE)
// first block that doesnt contain full valid_bytes will be marked as a \T\ (end) block

module block_decoder (
  input  logic        marker,
  input  logic [65:0] block_in,
  output logic [63:0] data_out,
  output logic [7:0]  valid_bytes
);

  assign data_out = block_in[65:2];

  always_comb begin
    casez ({marker,block_in[1:0],block_in[9:2]})
      {3'b1_??,8'h??} : valid_bytes = 8'b0000_0000;
      {3'b0_10,8'h??} : valid_bytes = 8'b1111_1111;
      {3'b0_01,8'h1E} : valid_bytes = 8'b0000_0000;
      {3'b0_01,8'h78} : valid_bytes = 8'b1111_1110;
      {3'b0_01,8'h87} : valid_bytes = 8'b0000_0000;
      {3'b0_01,8'h99} : valid_bytes = 8'b0000_0010;
      {3'b0_01,8'hAA} : valid_bytes = 8'b0000_0110;
      {3'b0_01,8'hB4} : valid_bytes = 8'b0000_1110;
      {3'b0_01,8'hCC} : valid_bytes = 8'b0001_1110;
      {3'b0_01,8'hD2} : valid_bytes = 8'b0011_1110;
      {3'b0_01,8'hE1} : valid_bytes = 8'b0111_1110;
      {3'b0_01,8'hFF} : valid_bytes = 8'b1111_1110;
      default         : valid_bytes = 8'b0000_0000;
    endcase
  end

endmodule : block_decoder
