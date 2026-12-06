`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;

    parameter SIZE = 1;
    reg [SIZE-1:0] din;
    reg clk;
    reg rst;
    reg se;
    reg [SIZE-1:0] si;
    wire [SIZE-1:0] q;
    wire [SIZE-1:0] so;

    // Instantiate the DUT
    dffr_async #(.SIZE(SIZE)) dut (
        .din(din),
        .clk(clk),
        .rst(rst),
        .q(q),
        .se(se),
        .si(si),
        .so(so)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units period
    end

    // Task to check output values
    task check_output;
        input [SIZE-1:0] expected_q;
        input [SIZE-1:0] expected_so;
        begin
            if (q !== expected_q) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Expected q = %b, got q = %b", expected_q, q); end
            end
            if (so !== expected_so) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Expected so = %b, got so = %b", expected_so, so); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        din = 1'b0;
        rst = 1'b0;
        se = 1'b0;
        si = {SIZE{1'b0}};
        
        // Test reset when clock is low
        rst = 1'b1; // Assert reset
        #1; // Wait for a time unit
        check_output({SIZE{1'b0}}, {SIZE{1'b0}}); // Check outputs
        rst = 1'b0; // Deassert reset
        #10; // Wait for some time

        // Test reset when clock is high
        rst = 1'b1; // Assert reset
        #1; // Wait for a time unit
        check_output({SIZE{1'b0}}, {SIZE{1'b0}}); // Check outputs
        rst = 1'b0; // Deassert reset
        #10; // Wait for some time

        // Test reset in normal mode
        din = 1'b1; // Set din to 1
        #10; // Wait for clock edge
        check_output(1'b1, 1'b1); // Check outputs
        
        rst = 1'b1; // Assert reset
        #1; // Wait for a time unit
        check_output({SIZE{1'b0}}, {SIZE{1'b0}}); // Check outputs
        rst = 1'b0; // Deassert reset
        #10; // Wait for some time

        // Test reset in scan mode
        se = 1'b1; // Enable scan mode
        si = 1'b1; // Set scan input to 1
        #10; // Wait for clock edge
        check_output(1'b1, 1'b1); // Check outputs
        
        rst = 1'b1; // Assert reset
        #1; // Wait for a time unit
        check_output({SIZE{1'b0}}, {SIZE{1'b0}}); // Check outputs
        rst = 1'b0; // Deassert reset
        #10; // Wait for some time

        // Final check to ensure all tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_NORMAL_CAPTURE =====
module tb_REQ_NORMAL_CAPTURE;
    reg __req_done = 1'b0;

  parameter SIZE = 1; // Define the size parameter for the DUT
  reg [SIZE-1:0] din; // Data input
  reg clk;           // Clock input
  reg rst;           // Reset input
  wire [SIZE-1:0] q; // Output from the DUT
  reg se;           // Scan enable input
  reg [SIZE-1:0] si; // Scan input
  wire [SIZE-1:0] so; // Scan output

  // Instantiate the DUT
  dffr_async #(.SIZE(SIZE)) dut (
    .din(din),
    .clk(clk),
    .rst(rst),
    .q(q),
    .se(se),
    .si(si),
    .so(so)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk; // 10 time units clock period
  end

  // Task to check the output against expected value
  task check_output(input [SIZE-1:0] expected);
    if (q !== expected) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Output mismatch: expected %b, got %b", expected, q); end
    end
  endtask

  // Test procedure
  initial begin
    // Test case 1: normal_zero
    rst = 1; // Assert reset
    din = 0; // Set data input to 0
    se = 0; // Disable scan mode
    #10; // Wait for a clock edge
    rst = 0; // Deassert reset
    #10; // Wait for a clock edge
    check_output(0); // Check if output is 0

    // Test case 2: normal_nonzero
    din = 8'b10101010; // Set data input to a non-zero value
    #10; // Wait for a clock edge
    check_output(8'b10101010); // Check if output matches input

    // Test case 3: normal_distinct_inputs
    din = 8'b11110000; // Set data input to a new value
    #10; // Wait for a clock edge
    check_output(8'b11110000); // Check if output matches input

    din = 8'b00001111; // Change data input again
    #10; // Wait for a clock edge
    check_output(8'b00001111); // Check if output matches input

    // If all tests pass
    $display("PASS: [REQ_NORMAL_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_SCAN_CAPTURE =====
module tb_REQ_SCAN_CAPTURE;
    reg __req_done = 1'b0;

  parameter SIZE = 1; // Define the size of the data
  reg [SIZE-1:0] din; // Data input
  reg clk;           // Clock input
  reg rst;           // Reset input
  reg se;            // Scan enable input
  reg [SIZE-1:0] si; // Scan input
  wire [SIZE-1:0] q; // Output from the DUT
  wire [SIZE-1:0] so; // Scan output from the DUT

  // Instantiate the DUT
  dffr_async #(.SIZE(SIZE)) dut (
    .din(din),
    .clk(clk),
    .rst(rst),
    .q(q),
    .se(se),
    .si(si),
    .so(so)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk; // 10 time units period
  end

  // Task to check the output
  task check_output(input [SIZE-1:0] expected);
    if (q !== expected) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Output mismatch: expected %b, got %b", expected, q); end
    end
    if (so !== expected) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Scan output mismatch: expected %b, got %b", expected, so); end
    end
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    din = 0;
    rst = 0;
    se = 0;
    si = 0;

    // Test scan_zero
    rst = 1; // Assert reset
    #10;
    rst = 0; // Deassert reset
    se = 1; // Enable scan mode
    si = 0; // Set scan input to zero
    #10; // Wait for clock edge
    check_output(si); // Check if output matches scan input

    // Test scan_nonzero
    si = 8'b10101010; // Set scan input to non-zero value
    #10; // Wait for clock edge
    check_output(si); // Check if output matches scan input

    // Test scan_distinct_inputs
    si = 8'b11110000; // Set scan input to a distinct value
    #10; // Wait for clock edge
    check_output(si); // Check if output matches scan input

    // End of tests
    $display("PASS: [REQ_SCAN_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module dffr_async_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_NORMAL_CAPTURE u_REQ_NORMAL_CAPTURE();
    tb_REQ_SCAN_CAPTURE u_REQ_SCAN_CAPTURE();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_NORMAL_CAPTURE.__req_done && u_REQ_SCAN_CAPTURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
