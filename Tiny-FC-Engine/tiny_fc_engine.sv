`timescale 1ns/1ps

module tiny_fc_engine #(
    parameter int NUM_INPUTS = 4,
    parameter int DATA_W     = 8,   // e.g. Q4.4 / INT8 activation width
    parameter int WEIGHT_W   = 8,   // e.g. Q4.4 / INT8 weight width
    parameter int BIAS_W     = 32,  // accumulator-aligned bias width
    parameter int OUT_W      = 32   // output width after ReLU / clamp
) (
    input  logic                 clk,
    input  logic                 rst_n,        // synchronous/async active-low reset

    // Control & status
    input  logic                 start,         // pulse to launch MAC pass
    input  logic                 clear_weights, // optional: invalidate loaded weights
    output logic                 busy,          // high while computing / draining
    output logic                 done,          // 1-cycle pulse when result is accepted

    // Activation input stream (Ready/Valid)
    input  logic                 act_valid,
    output logic                 act_ready,
    input  logic signed [DATA_W-1:0] act_data,

    // Weight load interface (Ready/Valid)
    input  logic                 wgt_valid,
    output logic                 wgt_ready,
    input  logic signed [WEIGHT_W-1:0] wgt_data,

    // Bias input (simple valid-captured or static before start)
    input  logic                 bias_valid,
    input  logic signed [BIAS_W-1:0] bias_data,

    // Result output stream (Ready/Valid)
    output logic                 out_valid,
    input  logic                 out_ready,
    output logic signed [OUT_W-1:0] out_data
);

    // Task 1 skeleton: tie off outputs safely until Tasks 2-7 are wired.
    // Replace these assignments when integrating the buffers, MAC, ReLU, and FSM.
    always_comb begin
        busy      = 1'b0;
        done      = 1'b0;
        act_ready = 1'b0;
        wgt_ready = 1'b0;
        out_valid = 1'b0;
        out_data  = '0;
    end

endmodule
