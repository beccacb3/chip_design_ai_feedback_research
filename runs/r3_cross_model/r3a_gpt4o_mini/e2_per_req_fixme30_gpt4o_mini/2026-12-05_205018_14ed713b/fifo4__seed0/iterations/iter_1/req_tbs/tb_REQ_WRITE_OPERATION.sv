module tb_REQ_WRITE_OPERATION;

  // Parameters
  parameter dw = 8;
  parameter FIFO_DEPTH = 4;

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

  // Task to clear the FIFO
  task clear_fifo;
    begin
      clr = 1;
      #10;
      clr = 0;
      #10;
    end
  endtask

  // Task to write data to FIFO
  task write_fifo(input [dw-1:0] data);
    begin
      din = data;
      we = 1;
      #10; // Wait for a clock edge
      we = 0;
      #10; // Wait for a clock edge
    end
  endtask

  // Task to check FIFO state
  task check_fifo_state(input [2:0] expected_wp, input [2:0] expected_rp, input expected_full, input expected_empty);
    begin
      if (full !== expected_full) 
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Expected full = %b, got full = %b", expected_full, full);
      if (empty !== expected_empty) 
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Expected empty = %b, got empty = %b", expected_empty, empty);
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

    // Reset the FIFO
    reset_fifo();

    // Check initial state (should be empty)
    check_fifo_state(0, 0, 0, 1); // wp=0, rp=0, full=0, empty=1

    // Write to the FIFO when empty
    write_fifo(8'hAA); // Write first data
    #10; // Wait for the next clock edge
    check_fifo_state(1, 0, 0, 0); // wp=1, rp=0, full=0, empty=0

    // Write to the FIFO when not full
    write_fifo(8'hBB); // Write second data
    #10; // Wait for the next clock edge
    check_fifo_state(2, 0, 0, 0); // wp=2, rp=0, full=0, empty=0

    // Write to the FIFO when not full
    write_fifo(8'hCC); // Write third data
    #10; // Wait for the next clock edge
    check_fifo_state(3, 0, 0, 0); // wp=3, rp=0, full=0, empty=0

    // Write to the FIFO when not full
    write_fifo(8'hDD); // Write fourth data
    #10; // Wait for the next clock edge
    check_fifo_state(0, 0, 1, 0); // wp=0, rp=0, full=1, empty=0

    // Attempt to write when full
    write_fifo(8'hEE); // This should not change the FIFO state
    #10; // Wait for the next clock edge
    check_fifo_state(0, 0, 1, 0); // wp=0, rp=0, full=1, empty=0

    // Clear the FIFO
    clear_fifo();
    check_fifo_state(0, 0, 0, 1); // wp=0, rp=0, full=0, empty=1

    // Write to the FIFO when empty again
    write_fifo(8'hFF); // Write first data after clear
    #10; // Wait for the next clock edge
    check_fifo_state(1, 0, 0, 0); // wp=1, rp=0, full=0, empty=0

    // End of tests
    $display("PASS: [REQ_WRITE_OPERATION]");
    $finish;
  end

endmodule
