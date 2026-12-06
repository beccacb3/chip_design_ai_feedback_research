module tb_REQ_CLEAR_OPERATION;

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
        $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO full flag mismatch");
      if (empty !== (expected_wp == expected_rp && !expected_gb)) 
        $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO empty flag mismatch");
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
    $finish;
  end

endmodule
