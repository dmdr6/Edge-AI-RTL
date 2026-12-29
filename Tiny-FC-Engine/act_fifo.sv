`timescale 1ns/1ps

module act_fifo #(
  parameter int DEPTH  = 4,
  parameter int DATA_W = 8
) (
  input  logic                        clk,
  input  logic                        rst_n,
  
  // Write side (Ready/Valid activation stream)
  input  logic                        wr_valid,
  output logic                        wr_ready,
  input  logic signed [DATA_W-1:0]    wr_data,
  
  // Read side (controlled by Layer Control FSM)
  input  logic                        pop,
  input  logic                        flush,     // optional clear before a new pass
  output logic signed [DATA_W-1:0]    rd_data,
  output logic                        empty,
  output logic                        full,
  output logic [$clog2(DEPTH+1)-1:0]  count
);

  localparam int ADDR_W = (DEPTH > 1) ? $clog2(DEPTH) : 1;

  logic signed [DATA_W-1:0] mem [0:DEPTH-1];
  logic [ADDR_W-1:0]        wr_ptr;
  logic [ADDR_W-1:0]        rd_ptr;
  logic [$clog2(DEPTH+1)-1:0] cnt;

  logic do_write;
  logic do_read;

  assign full     = (cnt == DEPTH);
  assign empty    = (cnt == 0);
  assign count    = cnt;
  assign wr_ready = !full;
  assign rd_data  = mem[rd_ptr];

  assign do_write = wr_valid && wr_ready;
  assign do_read  = pop && !empty;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      wr_ptr <= '0;
      rd_ptr <= '0;
      cnt    <= '0;
    end else if (flush) begin
      wr_ptr <= '0;
      rd_ptr <= '0;
      cnt    <= '0;
    end else begin
      if (do_write) begin
        mem[wr_ptr] <= wr_data;
        wr_ptr      <= (wr_ptr == DEPTH - 1) ? '0 : (wr_ptr + 1'b1);
      end
      
      if (do_read) begin
        rd_ptr <= (rd_ptr == DEPTH - 1) ? '0 : (rd_ptr + 1'b1);
      end
      
      case ({do_write, do_read})
        2'b10:   cnt <= cnt + 1'b1;
        2'b01:   cnt <= cnt - 1'b1;
        default: cnt <= cnt; // simultaneous read/write keeps count steady
      endcase
    end
  end

endmodule
