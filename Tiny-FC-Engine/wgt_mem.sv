`timescale 1ns/1ps

module wgt_mem #(
  parameter int DEPTH    = 4,
  parameter int WEIGHT_W = 8
) (
  input  logic                        clk,
  input  logic                        rst_n,
  
  // Weight load interface (Ready/Valid)
  input  logic                        wr_valid,
  output logic                        wr_ready,
  input  logic signed [WEIGHT_W-1:0]  wr_data,
  
  // Control & status
  input  logic                        clear_weights,
  output logic                        weights_loaded,
  output logic [$clog2(DEPTH+1)-1:0]  loaded_count,
  
  // Read side (for MAC pass)
  input  logic [$clog2(DEPTH)-1:0]    rd_addr,
  output logic signed [WEIGHT_W-1:0]  rd_data
);

  localparam int ADDR_W = (DEPTH > 1) ? $clog2(DEPTH) : 1;

  logic signed [WEIGHT_W-1:0] mem [0:DEPTH-1];
  logic [ADDR_W-1:0]          wr_ptr;
  logic [$clog2(DEPTH+1)-1:0] cnt;
  logic                       loaded_q;

  logic do_write;

  assign weights_loaded = loaded_q;
  assign loaded_count   = cnt;
  assign wr_ready       = !loaded_q;
  assign rd_data        = mem[rd_addr];
  assign do_write       = wr_valid && wr_ready;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      wr_ptr   <= '0;
      cnt      <= '0;
      loaded_q <= 1'b0;
    end else if (clear_weights) begin
      wr_ptr   <= '0;
      cnt      <= '0;
      loaded_q <= 1'b0;
    end else if (do_write) begin
      mem[wr_ptr] <= wr_data;
      
      if (cnt == DEPTH - 1) begin
        wr_ptr   <= '0;
        cnt      <= DEPTH[$clog2(DEPTH+1)-1:0];
        loaded_q <= 1'b1;
      end else begin
        wr_ptr <= wr_ptr + 1'b1;
        cnt    <= cnt + 1'b1;
      end
    end
  end

endmodule
