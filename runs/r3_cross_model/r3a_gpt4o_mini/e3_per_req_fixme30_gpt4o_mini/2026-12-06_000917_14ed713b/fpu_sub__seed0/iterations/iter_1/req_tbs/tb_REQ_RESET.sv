module tb_REQ_RESET;

  // Parameters
  localparam CLK_PERIOD = 10;

  // DUT Signals
  reg clk;
  reg rst;
  reg enable;
  reg [63:0] opa;
  reg [63:0] opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  // Instantiate the DUT
  fpu_sub dut (
    .clk(clk),
    .rst(rst),
    .enable(enable),
    .opa(opa),
    .opb(opb),
    .fpu_op(fpu_op),
    .sign(sign),
    .diff_2(diff_2),
    .exponent_2(exponent_2)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #(CLK_PERIOD / 2) clk = ~clk;
  end

  // Test procedure
  initial begin
    // Test reset behavior
    reset_asserted();
    reset_asserted_with_enable();
    
    $display("PASS: [REQ_RESET]");
    $finish;
  end

  // Task to check reset behavior
  task reset_asserted;
    begin
      // Assert reset
      rst = 1;
      enable = 0;
      opa = 64'h0;
      opb = 64'h0;
      fpu_op = 3'b000;

      // Wait for two clock cycles
      @(posedge clk);
      @(posedge clk);
      
      // Check outputs after reset
      if (sign !== 1'b0) 
        $fatal(1, "FAIL: [REQ_RESET] sign should be 0 after reset");
      if (diff_2 !== 56'h0) 
        $fatal(1, "FAIL: [REQ_RESET] diff_2 should be 0 after reset");
      if (exponent_2 !== 11'h0) 
        $fatal(1, "FAIL: [REQ_RESET] exponent_2 should be 0 after reset");

      // Deassert reset
      rst = 0;
      @(posedge clk);
    end
  endtask

  // Task to check reset behavior with enable
  task reset_asserted_with_enable;
    begin
      // Assert reset
      rst = 1;
      enable = 1; // Enable should not affect reset behavior
      opa = 64'h0;
      opb = 64'h0;
      fpu_op = 3'b000;

      // Wait for two clock cycles
      @(posedge clk);
      @(posedge clk);
      
      // Check outputs after reset
      if (sign !== 1'b0) 
        $fatal(1, "FAIL: [REQ_RESET] sign should be 0 after reset with enable");
      if (diff_2 !== 56'h0) 
        $fatal(1, "FAIL: [REQ_RESET] diff_2 should be 0 after reset with enable");
      if (exponent_2 !== 11'h0) 
        $fatal(1, "FAIL: [REQ_RESET] exponent_2 should be 0 after reset with enable");

      // Deassert reset
      rst = 0;
      @(posedge clk);
    end
  endtask

endmodule
