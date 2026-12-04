module tb_REQ_READ;
   // DUT parameters
   parameter W = 8;
   parameter DP = 4;
   parameter WR_FAST = 1;
   parameter RD_FAST = 1;
   parameter FULL_DP = DP;
   parameter EMPTY_DP = 0;
   parameter AW = 2;
   
   // Testbench signals
   reg wr_clk, wr_reset_n, wr_en;
   reg [W-1:0] wr_data;
   reg rd_clk, rd_reset_n, rd_en;
   wire [W-1:0] rd_data;
   wire full, empty, afull, aempty;
   
   // Clock generation
   initial begin
      wr_clk = 0;
      rd_clk = 0;
   end
   
   always #5 wr_clk = ~wr_clk;
   always #7 rd_clk = ~rd_clk;
   
   // DUT instantiation
   async_fifo #(
      .W(W),
      .DP(DP),
      .WR_FAST(WR_FAST),
      .RD_FAST(RD_FAST),
      .FULL_DP(FULL_DP),
      .EMPTY_DP(EMPTY_DP)
   ) dut (
      .wr_clk(wr_clk),
      .wr_reset_n(wr_reset_n),
      .wr_en(wr_en),
      .wr_data(wr_data),
      .full(full),
      .afull(afull),
      .rd_clk(rd_clk),
      .rd_reset_n(rd_reset_n),
      .rd_en(rd_en),
      .empty(empty),
      .aempty(aempty),
      .rd_data(rd_data)
   );
   
   // Testbench local variables
   reg [W-1:0] expected_data [0:DP-1];
   integer write_count, read_count;
   integer i;
   reg [W-1:0] test_data;
   
   // Task: Reset both clock domains
   task reset_dut;
      begin
         wr_reset_n = 0;
         rd_reset_n = 0;
         wr_en = 0;
         rd_en = 0;
         wr_data = 0;
         repeat (3) @(posedge wr_clk);
         repeat (3) @(posedge rd_clk);
         wr_reset_n = 1;
         rd_reset_n = 1;
         repeat (5) @(posedge wr_clk);
         repeat (5) @(posedge rd_clk);
      end
   endtask
   
   // Task: Wait for synchronization to settle
   task wait_sync;
      begin
         repeat (6) @(posedge rd_clk);
         repeat (6) @(posedge wr_clk);
      end
   endtask
   
   // Task: Write data to FIFO
   task write_fifo;
      input [W-1:0] data;
      begin
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = data;
         @(posedge wr_clk);
         #1;
         if (full) begin
            $fatal(1, "FAIL: [REQ_READ] Write attempted when full");
         end
         wr_en = 0;
         wr_data = 0;
         // Allow write pointer to synchronize to read domain
         wait_sync;
      end
   endtask
   
   // Task: Read data from FIFO and check
   task read_fifo;
      input [W-1:0] expected;
      begin
         // Wait for synchronization and check not empty before reading
         wait_sync;
         @(negedge rd_clk);
         #1;
         if (empty) begin
            $fatal(1, "FAIL: [REQ_READ] Read attempted when empty");
         end
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         if (rd_data !== expected) begin
            $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %0h, got %0h", expected, rd_data);
         end
         rd_en = 0;
         // Allow read pointer to synchronize to write domain
         wait_sync;
      end
   endtask
   
   // Task: Check FIFO empty state
   task check_empty;
      begin
         wait_sync;
         @(negedge rd_clk);
         #1;
         if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should be empty");
         end
      end
   endtask
   
   // Task: Check FIFO non-empty state
   task check_not_empty;
      begin
         wait_sync;
         @(negedge rd_clk);
         #1;
         if (empty) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should not be empty");
         end
      end
   endtask
   
   // Task: Check FIFO full state
   task check_full;
      begin
         wait_sync;
         @(negedge wr_clk);
         #1;
         if (!full) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should be full");
         end
      end
   endtask
   
   // Task: Check FIFO not full state
   task check_not_full;
      begin
         wait_sync;
         @(negedge wr_clk);
         #1;
         if (full) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should not be full");
         end
      end
   endtask
   
   // Main test sequence
   initial begin
      // Initialize
      write_count = 0;
      read_count = 0;
      
      // Reset DUT
      reset_dut;
      
      // Test 1: read_disabled - Read with rd_en=0 should not change state
      $display("Test 1: read_disabled");
      // Write one data item
      test_data = 8'hA5;
      write_fifo(test_data);
      expected_data[0] = test_data;
      write_count = 1;
      
      // Attempt read with rd_en=0
      wait_sync;
      @(negedge rd_clk);
      rd_en = 0;
      @(posedge rd_clk);
      #1;
      // FIFO should still have data
      check_not_empty;
      // Data should still be available
      if (rd_data !== expected_data[0]) begin
         $fatal(1, "FAIL: [REQ_READ] Data changed with rd_en=0");
      end
      
      // Test 2: read_enabled - Read with rd_en=1 should retrieve data
      $display("Test 2: read_enabled");
      read_fifo(expected_data[0]);
      read_count = 1;
      // FIFO should now be empty
      check_empty;
      
      // Test 3: read_zero - Read data value 0
      $display("Test 3: read_zero");
      test_data = 8'h00;
      write_fifo(test_data);
      expected_data[0] = test_data;
      write_count = 1;
      read_fifo(expected_data[0]);
      read_count = 1;
      check_empty;
      
      // Test 4: read_nonzero - Read data value non-zero
      $display("Test 4: read_nonzero");
      test_data = 8'hFF;
      write_fifo(test_data);
      expected_data[0] = test_data;
      write_count = 1;
      read_fifo(expected_data[0]);
      read_count = 1;
      check_empty;
      
      // Test 5: read_last_address - Read from last address in FIFO
      $display("Test 5: read_last_address");
      // Fill FIFO completely
      for (i = 0; i < DP; i = i + 1) begin
         test_data = i + 1;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      check_full;
      
      // Read all data in order
      for (i = 0; i < DP; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      check_empty;
      
      // Test 6: Sequential reads maintain FIFO order
      $display("Test 6: FIFO order");
      // Write multiple items
      for (i = 0; i < DP; i = i + 1) begin
         test_data = 8'h10 + i;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      
      // Read and verify order
      for (i = 0; i < DP; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      check_empty;
      
      // Test 7: Read after write without delay
      $display("Test 7: Read after write");
      test_data = 8'h55;
      write_fifo(test_data);
      expected_data[0] = test_data;
      write_count = write_count + 1;
      
      // Read immediately
      read_fifo(expected_data[0]);
      read_count = read_count + 1;
      check_empty;
      
      // Test 8: Multiple reads with interleaved writes
      $display("Test 8: Interleaved read/write");
      for (i = 0; i < DP; i = i + 1) begin
         test_data = 8'hA0 + i;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      
      // Read half, write more, read rest
      for (i = 0; i < DP/2; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      
      // Write more data
      for (i = DP/2; i < DP; i = i + 1) begin
         test_data = 8'hB0 + i;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      
      // Read remaining original data
      for (i = DP/2; i < DP; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      
      // Read newly written data
      for (i = DP/2; i < DP; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      check_empty;
      
      // Test 9: Read when FIFO is full
      $display("Test 9: Read when full");
      // Fill FIFO
      for (i = 0; i < DP; i = i + 1) begin
         test_data = 8'hC0 + i;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      check_full;
      
      // Read one item
      read_fifo(expected_data[0]);
      read_count = read_count + 1;
      check_not_full;
      
      // Read remaining
      for (i = 1; i < DP; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      check_empty;
      
      // Test 10: Read with data value at boundaries
      $display("Test 10: Boundary values");
      // Test min and max values
      test_data = 8'h00;
      write_fifo(test_data);
      expected_data[0] = test_data;
      write_count = write_count + 1;
      
      test_data = 8'hFF;
      write_fifo(test_data);
      expected_data[1] = test_data;
      write_count = write_count + 1;
      
      read_fifo(expected_data[0]);
      read_count = read_count + 1;
      read_fifo(expected_data[1]);
      read_count = read_count + 1;
      check_empty;
      
      // Test 11: Read with rd_en=1 when FIFO empty (should not change state)
      $display("Test 11: Read when empty");
      check_empty;
      wait_sync;
      @(negedge rd_clk);
      rd_en = 1;
      @(posedge rd_clk);
      #1;
      rd_en = 0;
      // FIFO should still be empty
      check_empty;
      
      // Test 12: Continuous reads
      $display("Test 12: Continuous reads");
      // Fill FIFO
      for (i = 0; i < DP; i = i + 1) begin
         test_data = 8'hD0 + i;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      
      // Read all with continuous rd_en
      wait_sync;
      @(negedge rd_clk);
      rd_en = 1;
      for (i = 0; i < DP; i = i + 1) begin
         @(posedge rd_clk);
         #1;
         if (rd_data !== expected_data[i]) begin
            $fatal(1, "FAIL: [REQ_READ] Continuous read mismatch at index %0d: expected %0h, got %0h", 
                   i, expected_data[i], rd_data);
         end
         read_count = read_count + 1;
      end
      rd_en = 0;
      check_empty;
      
      // All tests passed
      $display("PASS: [REQ_READ]");
      $finish;
   end
   
   // Timeout watchdog
   initial begin
      #50000;
      $fatal(1, "FAIL: [REQ_READ] Testbench timeout");
   end
   
endmodule
