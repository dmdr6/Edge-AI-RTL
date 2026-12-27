`timescale 1ns/1ps

module mac_int8 #(
  parameter bit ENABLE_SATURATION = 1'b1
) (
  input  logic               clk,
  input  logic               rst_n,        // Active-low synchronous reset
  input  logic               clear_acc,    // Clears accumulator before adding current product
  input  logic               valid_in,     // Qualifies inputs a, b, and clear_acc
  input  logic signed [7:0]  a,            // Signed INT8 operand
  input  logic signed [7:0]  b,            // Signed INT8 operand
  output logic signed [31:0] acc_out,      // INT32 accumulated output
  output logic               valid_out,    // Pulses when acc_out updates
  output logic               sat_overflow  // Asserted if clamping occurred on this cycle
);
  
  localparam logic signed [31:0] INT32_MAX = 32'sh7FFF_FFFF;
  localparam logic signed [31:0] INT32_MIN = 32'sh8000_0000;

  // 16-bit signed product of two INT8 operands
  logic signed [15:0] prod;
  // Widened 33-bit sum prevents wraparound before saturation check
  logic signed [32:0] base_acc;
  logic signed [32:0] next_acc_wide;
  logic               hit_max;
  logic               hit_min;

  always_comb begin
    prod = a * b;
    base_acc = clear_acc ? 33'sd0 : {{1{acc_out[31]}}, acc_out};
    next_acc_wide = base_acc + {{17{prod[15]}}, prod};
    
    hit_max = (next_acc_wide > {{1{INT32_MAX[31]}}, INT32_MAX});
    hit_min = (next_acc_wide < {{1{INT32_MIN[31]}}, INT32_MIN});
  end
  
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      acc_out      <= 32'sd0;
      valid_out    <= 1'b0;
      sat_overflow <= 1'b0;
    end else begin
      valid_out <= valid_in;
      
      if (valid_in) begin
        if (ENABLE_SATURATION) begin
          if (hit_max) begin
            acc_out      <= INT32_MAX;
            sat_overflow <= 1'b1;
          end else if (hit_min) begin
            acc_out      <= INT32_MIN;
            sat_overflow <= 1'b1;
          end else begin
            acc_out      <= next_acc_wide[31:0];
            sat_overflow <= 1'b0;
          end
        end else begin
          // Wraparound mode (two's-complement truncation)
          acc_out      <= next_acc_wide[31:0];
          sat_overflow <= (hit_max || hit_min);
        end
      end else begin
        sat_overflow <= 1'b0;
      end
    end
  end

endmodule
