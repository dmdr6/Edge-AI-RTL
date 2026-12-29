`timescale 1ns/1ps

module mac_pipe #(
  parameter int DATA_W   = 8,
  parameter int WEIGHT_W = 8,
  parameter int ACC_W    = 32
) (
  input  logic                        clk,
  input  logic                        rst_n,

  // Control
  input  logic                        clear_acc,   // clears accumulator at start of pass
  input  logic                        in_valid,    // 1 when (act, wgt) pair is valid
  input  logic                        bias_load,   // 1 on first cycle to seed bias
  input  logic signed [ACC_W-1:0]     bias_data,   // accumulator-aligned bias

  // Operands
  input  logic signed [DATA_W-1:0]    act_data,
  input  logic signed [WEIGHT_W-1:0]  wgt_data,

  // Pipelined output (2-stage latency: multiply -> accumulate)
  output logic                        out_valid,
  output logic signed [ACC_W-1:0]     acc_out
);

  localparam int PROD_W = DATA_W + WEIGHT_W;

  // Stage 1: Registered product & control
  logic signed [PROD_W-1:0] prod_q;
  logic                     valid_s1_q;
  logic                     bias_load_s1_q;
  logic signed [ACC_W-1:0]  bias_s1_q;

  // Stage 2: Accumulator & valid
  logic signed [ACC_W-1:0]  acc_q;
  logic                     valid_s2_q;

  wire signed [PROD_W-1:0] prod_comb = act_data * wgt_data;
  wire signed [ACC_W-1:0]  prod_ext  = {{(ACC_W-PROD_W){prod_comb[PROD_W-1]}}, prod_comb};

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      prod_q         <= '0;
      valid_s1_q     <= 1'b0;
      bias_load_s1_q <= 1'b0;
      bias_s1_q      <= '0;
    end else if (clear_acc) begin
      prod_q         <= '0;
      valid_s1_q     <= 1'b0;
      bias_load_s1_q <= 1'b0;
      bias_s1_q      <= '0;
    end else begin
      valid_s1_q     <= in_valid;
      bias_load_s1_q <= bias_load;
      bias_s1_q      <= bias_data;
      if (in_valid) begin
        prod_q <= prod_comb;
      end
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      acc_q      <= '0;
      valid_s2_q <= 1'b0;
    end else if (clear_acc) begin
      acc_q      <= '0;
      valid_s2_q <= 1'b0;
    end else begin
      valid_s2_q <= valid_s1_q;
      if (bias_load_s1_q && valid_s1_q) begin
        acc_q <= bias_s1_q + {{(ACC_W-PROD_W){prod_q[PROD_W-1]}}, prod_q};
      end else if (valid_s1_q) begin
        acc_q <= acc_q + {{(ACC_W-PROD_W){prod_q[PROD_W-1]}}, prod_q};
      end else if (bias_load_s1_q) begin
        acc_q <= bias_s1_q;
      end
    end
  end

  assign out_valid = valid_s2_q;
  assign acc_out   = acc_q;

endmodule
