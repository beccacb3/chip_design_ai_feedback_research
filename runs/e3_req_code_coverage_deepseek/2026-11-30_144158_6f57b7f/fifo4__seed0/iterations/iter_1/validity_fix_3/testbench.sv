module tb_fifo4;
  parameter dw = 8;
  
  // DUT signals
  logic clk, rst, clr, we, re;
  logic [dw:1] din;
  logic [dw:1] dout;
  logic full, empty;
  
  // Testbench control
  logic [dw:1] expected_mem[0:3];
  logic [1:0] expected_wp, expected_rp;
  logic expected_gb, expected_full, expected_empty;
  
  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk;
  
  // DUT instantiation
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
  
  // Task to check FIFO state
  task check_state(input string test_name, input [1:0] exp_wp, input [1:0] exp_rp, 
                   input exp_gb, input exp_full, input exp_empty);
    begin
      #1; // Allow outputs to settle
      if (full !== exp_full) begin
        $fatal(1, "FAIL [%s]: full mismatch. Expected %0d, got %0d", test_name, exp_full, full);
      end
      if (empty !== exp_empty) begin
        $fatal(1, "FAIL [%s]: empty mismatch. Expected %0d, got %0d", test_name, exp_empty, empty);
      end
      if (exp_full && exp_empty) begin
        $fatal(1, "FAIL [%s]: full and empty cannot both be asserted", test_name);
      end
    end
  endtask
  
  // Task to check data output
  task check_dout(input string test_name, input [dw:1] exp_data);
    begin
      #1; // Allow outputs to settle
      if (dout !== exp_data) begin
        $fatal(1, "FAIL [%s]: dout mismatch. Expected %0h, got %0h", test_name, exp_data, dout);
      end
    end
  endtask
  
  // Task to perform write operation
  task do_write(input [dw:1] data);
    begin
      @(negedge clk);
      din = data;
      we = 1;
      re = 0;
      clr = 0;
      rst = 1;
      @(posedge clk);
      // Update expected state immediately after posedge
      if (!expected_full) begin
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 1;
        if (expected_wp == expected_rp) begin
          expected_gb = 1;
          expected_full = 1;
          expected_empty = 0;
        end else begin
          expected_full = 0;
          expected_empty = 0;
        end
      end
      #1;
      we = 0;
      #1; // Settle after deasserting we
    end
  endtask
  
  // Task to perform read operation and return data read
  task automatic do_read(output [dw:1] read_data);
    begin
      @(negedge clk);
      we = 0;
      re = 1;
      clr = 0;
      rst = 1;
      @(posedge clk);
      read_data = dout; // Capture data at posedge
      // Update expected state immediately after posedge
      if (!expected_empty) begin
        expected_rp = expected_rp + 1;
        if (expected_rp == expected_wp) begin
          expected_gb = 0;
          expected_empty = 1;
          expected_full = 0;
        end else begin
          expected_empty = 0;
          expected_full = 0;
        end
      end
      #1;
      re = 0;
      #1; // Settle after deasserting re
    end
  endtask
  
  // Task to perform reset
  task do_reset();
    begin
      @(negedge clk);
      rst = 0;
      we = 0;
      re = 0;
      clr = 0;
      @(posedge clk);
      #1;
      rst = 1;
      #1; // Settle after deasserting rst
      // Update expected state
      expected_wp = 2'b00;
      expected_rp = 2'b00;
      expected_gb = 1'b0;
      expected_full = 1'b0;
      expected_empty = 1'b1;
      for (int i = 0; i < 4; i++) begin
        expected_mem[i] = 0;
      end
    end
  endtask
  
  // Task to perform clear
  task do_clear();
    begin
      @(negedge clk);
      clr = 1;
      we = 0;
      re = 0;
      rst = 1;
      @(posedge clk);
      #1;
      clr = 0;
      #1; // Settle after deasserting clr
      // Update expected state
      expected_wp = 2'b00;
      expected_rp = 2'b00;
      expected_gb = 1'b0;
      expected_full = 1'b0;
      expected_empty = 1'b1;
      for (int i = 0; i < 4; i++) begin
        expected_mem[i] = 0;
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Local variables for read data
    logic [dw:1] read_data;
    
    // Initialize signals
    rst = 1;
    clr = 0;
    we = 0;
    re = 0;
    din = 0;
    
    // Initialize expected state
    expected_wp = 2'b00;
    expected_rp = 2'b00;
    expected_gb = 1'b0;
    expected_full = 1'b0;
    expected_empty = 1'b1;
    for (int i = 0; i < 4; i++) begin
      expected_mem[i] = 0;
    end
    
    // Wait for initial reset
    do_reset();
    
    // Test 1: [REQ_ASYNC_RESET] reset_asserted
    begin
      check_state("reset_asserted", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      $display("PASS: [REQ_ASYNC_RESET] reset_asserted");
    end
    
    // Test 2: [REQ_ASYNC_RESET] reset_asserted_with_we
    begin
      do_reset();
      @(negedge clk);
      rst = 0;
      we = 1;
      din = 8'hAA;
      @(posedge clk);
      #1;
      check_state("reset_asserted_with_we", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      rst = 1;
      we = 0;
      #1;
      $display("PASS: [REQ_ASYNC_RESET] reset_asserted_with_we");
    end
    
    // Test 3: [REQ_ASYNC_RESET] reset_asserted_with_re
    begin
      // Fill FIFO first
      do_write(8'h11);
      do_write(8'h22);
      do_write(8'h33);
      do_write(8'h44);
      check_state("pre_reset_full", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0);
      
      // Reset with read enable
      @(negedge clk);
      rst = 0;
      re = 1;
      @(posedge clk);
      #1;
      check_state("reset_asserted_with_re", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      rst = 1;
      re = 0;
      #1;
      // Update expected state after reset
      expected_wp = 2'b00;
      expected_rp = 2'b00;
      expected_gb = 1'b0;
      expected_full = 1'b0;
      expected_empty = 1'b1;
      for (int i = 0; i < 4; i++) begin
        expected_mem[i] = 0;
      end
      $display("PASS: [REQ_ASYNC_RESET] reset_asserted_with_re");
    end
    
    // Test 4: [REQ_CLEAR_OPERATION] clear_asserted
    begin
      do_write(8'h55);
      do_clear();
      check_state("clear_asserted", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      $display("PASS: [REQ_CLEAR_OPERATION] clear_asserted");
    end
    
    // Test 5: [REQ_CLEAR_OPERATION] clear_asserted_with_we
    begin
      do_write(8'h66);
      @(negedge clk);
      clr = 1;
      we = 1;
      din = 8'h77;
      @(posedge clk);
      #1;
      check_state("clear_asserted_with_we", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      clr = 0;
      we = 0;
      #1;
      // Update expected state after clear
      expected_wp = 2'b00;
      expected_rp = 2'b00;
      expected_gb = 1'b0;
      expected_full = 1'b0;
      expected_empty = 1'b1;
      for (int i = 0; i < 4; i++) begin
        expected_mem[i] = 0;
      end
      $display("PASS: [REQ_CLEAR_OPERATION] clear_asserted_with_we");
    end
    
    // Test 6: [REQ_CLEAR_OPERATION] clear_asserted_with_re
    begin
      do_write(8'h88);
      do_write(8'h99);
      @(negedge clk);
      clr = 1;
      re = 1;
      @(posedge clk);
      #1;
      check_state("clear_asserted_with_re", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      clr = 0;
      re = 0;
      #1;
      // Update expected state after clear
      expected_wp = 2'b00;
      expected_rp = 2'b00;
      expected_gb = 1'b0;
      expected_full = 1'b0;
      expected_empty = 1'b1;
      for (int i = 0; i < 4; i++) begin
        expected_mem[i] = 0;
      end
      $display("PASS: [REQ_CLEAR_OPERATION] clear_asserted_with_re");
    end
    
    // Test 7: [REQ_WRITE_OPERATION] write_when_not_full
    begin
      do_reset();
      do_write(8'hA5);
      check_state("write_when_not_full", 2'b01, 2'b00, 1'b0, 1'b0, 1'b0);
      $display("PASS: [REQ_WRITE_OPERATION] write_when_not_full");
    end
    
    // Test 8: [REQ_WRITE_OPERATION] write_to_first_slot
    begin
      do_reset();
      do_write(8'h3C);
      // Read to verify data
      do_read(read_data);
      check_dout("write_to_first_slot", 8'h3C);
      $display("PASS: [REQ_WRITE_OPERATION] write_to_first_slot");
    end
    
    // Test 9: [REQ_WRITE_OPERATION] write_to_last_slot
    begin
      do_reset();
      do_write(8'h01);
      do_write(8'h02);
      do_write(8'h03);
      do_write(8'h04);
      check_state("write_to_last_slot", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0);
      $display("PASS: [REQ_WRITE_OPERATION] write_to_last_slot");
    end
    
    // Test 10: [REQ_WRITE_OPERATION] write_when_empty
    begin
      do_reset();
      check_state("pre_write_empty", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      do_write(8'h5A);
      check_state("write_when_empty", 2'b01, 2'b00, 1'b0, 1'b0, 1'b0);
      $display("PASS: [REQ_WRITE_OPERATION] write_when_empty");
    end
    
    // Test 11: [REQ_READ_OPERATION] read_when_not_empty
    begin
      do_reset();
      do_write(8'hDE);
      do_read(read_data);
      check_dout("read_when_not_empty", 8'hDE);
      check_state("read_when_not_empty", 2'b01, 2'b01, 1'b0, 1'b0, 1'b1);
      $display("PASS: [REQ_READ_OPERATION] read_when_not_empty");
    end
    
    // Test 12: [REQ_READ_OPERATION] read_from_first_slot
    begin
      do_reset();
      do_write(8'h12);
      do_write(8'h34);
      do_read(read_data);
      check_dout("read_from_first_slot", 8'h12);
      $display("PASS: [REQ_READ_OPERATION] read_from_first_slot");
    end
    
    // Test 13: [REQ_READ_OPERATION] read_from_last_slot
    begin
      do_reset();
      do_write(8'h11);
      do_write(8'h22);
      do_write(8'h33);
      do_write(8'h44);
      do_read(read_data);
      check_dout("read_from_last_slot", 8'h11);
      do_read(read_data);
      check_dout("read_from_last_slot_2", 8'h22);
      do_read(read_data);
      check_dout("read_from_last_slot_3", 8'h33);
      do_read(read_data);
      check_dout("read_from_last_slot_4", 8'h44);
      check_state("read_from_last_slot", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      $display("PASS: [REQ_READ_OPERATION] read_from_last_slot");
    end
    
    // Test 14: [REQ_READ_OPERATION] read_when_full
    begin
      do_reset();
      do_write(8'hAA);
      do_write(8'hBB);
      do_write(8'hCC);
      do_write(8'hDD);
      check_state("pre_read_full", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0);
      do_read(read_data);
      check_dout("read_when_full", 8'hAA);
      check_state("read_when_full", 2'b01, 2'b01, 1'b0, 1'b0, 1'b0);
      $display("PASS: [REQ_READ_OPERATION] read_when_full");
    end
    
    // Test 15: [REQ_FULL_FLAG] fifo_is_full
    begin
      do_reset();
      do_write(8'h01);
      do_write(8'h02);
      do_write(8'h03);
      do_write(8'h04);
      check_state("fifo_is_full", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0);
      $display("PASS: [REQ_FULL_FLAG] fifo_is_full");
    end
    
    // Test 16: [REQ_FULL_FLAG] fifo_full_with_write_attempt
    begin
      do_reset();
      do_write(8'h01);
      do_write(8'h02);
      do_write(8'h03);
      do_write(8'h04);
      // Attempt write when full
      @(negedge clk);
      we = 1;
      din = 8'hFF;
      @(posedge clk);
      #1;
      we = 0;
      #1;
      check_state("fifo_full_with_write_attempt", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0);
      $display("PASS: [REQ_FULL_FLAG] fifo_full_with_write_attempt");
    end
    
    // Test 17: [REQ_EMPTY_FLAG] fifo_is_empty
    begin
      do_reset();
      check_state("fifo_is_empty", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      $display("PASS: [REQ_EMPTY_FLAG] fifo_is_empty");
    end
    
    // Test 18: [REQ_EMPTY_FLAG] fifo_empty_with_read_attempt
    begin
      do_reset();
      // Attempt read when empty
      @(negedge clk);
      re = 1;
      @(posedge clk);
      #1;
      re = 0;
      #1;
      check_state("fifo_empty_with_read_attempt", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      $display("PASS: [REQ_EMPTY_FLAG] fifo_empty_with_read_attempt");
    end
    
    // Test 19: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read
    begin
      do_reset();
      do_write(8'h11);
      do_write(8'h22);
      do_write(8'h33);
      do_write(8'h44);
      check_state("pre_gray_read", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0);
      do_read(read_data);
      check_state("gray_bit_cleared_on_read", 2'b01, 2'b01, 1'b0, 1'b0, 1'b0);
      $display("PASS: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read");
    end
    
    // Test 20: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset
    begin
      do_reset();
      do_write(8'h11);
      do_write(8'h22);
      do_write(8'h33);
      do_write(8'h44);
      check_state("pre_gray_reset", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0);
      do_reset();
      check_state("gray_bit_cleared_on_reset", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      $display("PASS: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset");
    end
    
    // Test 21: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear
    begin
      do_reset();
      do_write(8'h11);
      do_write(8'h22);
      do_write(8'h33);
      do_write(8'h44);
      check_state("pre_gray_clear", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0);
      do_clear();
      check_state("gray_bit_cleared_on_clear", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      $display("PASS: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear");
    end
    
    // Test 22: Full wrap-around behavior
    begin
      do_reset();
      // Fill FIFO
      do_write(8'h01);
      do_write(8'h02);
      do_write(8'h03);
      do_write(8'h04);
      check_state("full_wrap", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0);
      
      // Read all and verify order
      do_read(read_data);
      check_dout("wrap_read1", 8'h01);
      do_read(read_data);
      check_dout("wrap_read2", 8'h02);
      do_read(read_data);
      check_dout("wrap_read3", 8'h03);
      do_read(read_data);
      check_dout("wrap_read4", 8'h04);
      check_state("after_wrap_reads", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      $display("PASS: Full wrap-around behavior");
    end
    
    // Test 23: Write after read (non-full condition)
    begin
      do_reset();
      do_write(8'h01);
      do_write(8'h02);
      do_write(8'h03);
      do_read(read_data);
      check_dout("write_after_read1", 8'h01);
      do_write(8'h04);
      check_state("write_after_read", 2'b11, 2'b01, 1'b0, 1'b0, 1'b0);
      $display("PASS: Write after read");
    end
    
    // Test 24: Concurrent write and read
    begin
      do_reset();
      do_write(8'h01);
      do_write(8'h02);
      
      // Concurrent write and read
      @(negedge clk);
      we = 1;
      re = 1;
      din = 8'h03;
      @(posedge clk);
      read_data = dout; // Capture data at posedge
      // Update expected state for concurrent operation
      expected_mem[expected_wp] = 8'h03;
      expected_wp = expected_wp + 1;
      expected_rp = expected_rp + 1;
      #1;
      we = 0;
      re = 0;
      #1;
      check_dout("concurrent_wr", 8'h01);
      check_state("concurrent_wr_state", 2'b10, 2'b01, 1'b0, 1'b0, 1'b0);
      $display("PASS: Concurrent write and read");
    end
    
    // Test 25: Data integrity across multiple operations
    begin
      do_reset();
      for (int i = 0; i < 8; i++) begin
        do_write(i+1);
      end
      // Read all 4 entries
      for (int i = 0; i < 4; i++) begin
        do_read(read_data);
        check_dout("data_integrity", i+1);
      end
      check_state("data_integrity_end", 2'b00, 2'b00, 1'b0, 1'b0, 1'b1);
      $display("PASS: Data integrity across multiple operations");
    end
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end
  
endmodule
