`timescale 1ns/1ps

// ===== Requirement Group: REQ_CLEAR_OPERATION =====
module tb_REQ_CLEAR_OPERATION;
    reg __req_done = 1'b0;

  // Parameters
  parameter dw = 8; // Data width
  parameter FIFO_DEPTH = 4; // FIFO depth

  // DUT signals
  reg clk;
  reg rst;
  reg clr;
  reg [dw-1:0] din;
  reg we;
  reg re;
  wire [dw-1:0] dout;
  wire full;
  wire empty;

  // Instantiate the DUT
  fifo4 #(.dw(dw)) dut (
    .clk(clk),
    .rst(rst),
    .clr(clr),
    .din(din),
    .we(we),
    .dout(dout),
    .re(re),
    .full(full),
    .empty(empty)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk; // 10 time units clock period
  end

  // Task to reset the FIFO
  task reset_fifo;
    begin
      rst = 1;
      #10;
      rst = 0;
      #10;
    end
  endtask

  // Task to check FIFO state
  task check_fifo_state(input int expected_wp, input int expected_rp, input int expected_gb);
    begin
      if (full !== (expected_wp == expected_rp && expected_gb)) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO full flag mismatch"); end
      if (empty !== (expected_wp == expected_rp && !expected_gb)) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO empty flag mismatch"); end
    end
  endtask

  // Task to clear the FIFO and check state
  task clear_fifo_and_check;
    begin
      clr = 1; // Assert clear
      #10; // Wait for a clock edge
      clr = 0; // Deassert clear
      #10; // Wait for a clock edge

      // Check that FIFO is cleared
      check_fifo_state(0, 0, 0); // wp = 0, rp = 0, gb = 0
    end
  endtask

  // Task to write to FIFO
  task write_fifo(input [dw-1:0] data);
    begin
      din = data;
      we = 1; // Enable write
      #10; // Wait for a clock edge
      we = 0; // Disable write
      #10; // Wait for a clock edge
    end
  endtask

  // Task to read from FIFO
  task read_fifo;
    begin
      re = 1; // Enable read
      #10; // Wait for a clock edge
      re = 0; // Disable read
      #10; // Wait for a clock edge
    end
  endtask

  // Test sequence
  initial begin
    // Initialize signals
    rst = 0;
    clr = 0;
    we = 0;
    re = 0;
    din = 0;

    // Reset the FIFO
    reset_fifo();

    // Clear FIFO
    clear_fifo_and_check();

    // Write to FIFO and then clear
    write_fifo(8'hAA);
    clear_fifo_and_check(); // Check after write and clear

    // Write to FIFO and read, then clear
    write_fifo(8'hBB);
    read_fifo();
    clear_fifo_and_check(); // Check after read and clear

    // If all checks pass
    $display("PASS: [REQ_CLEAR_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_GRAY_BIT_MANAGEMENT =====
module tb_REQ_GRAY_BIT_MANAGEMENT;
    reg __req_done = 1'b0;

    // Parameters
    parameter dw = 8;

    // DUT Signals
    reg clk;
    reg rst;
    reg clr;
    reg [dw-1:0] din;
    reg we;
    reg re;
    wire [dw-1:0] dout;
    wire full;
    wire empty;

    // Instantiate the DUT
    fifo4 #(.dw(dw)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units period
    end

    // Task to reset the DUT
    task reset_dut;
        begin
            rst = 1;
            #10;
            rst = 0;
            #10; // Wait for reset to settle
        end
    endtask

    // Task to clear the DUT
    task clear_dut;
        begin
            clr = 1;
            #10;
            clr = 0;
            #10; // Wait for clear to settle
        end
    endtask

    // Task to write data to the FIFO
    task write_fifo(input [dw-1:0] data);
        begin
            din = data;
            we = 1;
            #10; // Wait for write to settle
            we = 0;
            #10; // Wait for next operation
        end
    endtask

    // Task to read data from the FIFO
    task read_fifo;
        begin
            re = 1;
            #10; // Wait for read to settle
            re = 0;
            #10; // Wait for next operation
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;

        // Test gray bit cleared on read
        reset_dut();
        write_fifo(8'hAA);
        write_fifo(8'hBB);
        read_fifo();
        #10; // Wait for FIFO state to settle
        if (empty !== 1 || full !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read: FIFO not empty after read."); end
        end

        // Check gray bit cleared on reset
        reset_dut();
        #10; // Wait for FIFO state to settle
        if (empty !== 1 || full !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset: FIFO not empty after reset."); end
        end

        // Check gray bit cleared on clear
        write_fifo(8'hCC);
        write_fifo(8'hDD);
        clear_dut();
        #10; // Wait for FIFO state to settle
        if (empty !== 1 || full !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear: FIFO not empty after clear."); end
        end

        // If all checks pass
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fifo4_combined_tb;
    tb_REQ_CLEAR_OPERATION u_REQ_CLEAR_OPERATION();
    tb_REQ_GRAY_BIT_MANAGEMENT u_REQ_GRAY_BIT_MANAGEMENT();

    initial begin
        wait (u_REQ_CLEAR_OPERATION.__req_done && u_REQ_GRAY_BIT_MANAGEMENT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
