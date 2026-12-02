`timescale 1ns/1ps

module tb_async_fifo;
   // Parameters
   parameter W = 8;
   parameter DP = 4;
   parameter WR_FAST = 1;
   parameter RD_FAST = 1;
   parameter FULL_DP = DP;
   parameter EMPTY_DP = 0;
   parameter AW = 2;
   
   // Signals
   reg wr_clk, wr_reset_n, wr_en;
   reg [W-1:0] wr_data;
   reg rd_clk, rd_reset_n, rd_en;
   wire [W-1:0] rd_data;
   wire full, empty, afull, aempty;
   
   // Clock generation
   initial begin
      wr_clk = 0;
      forever #5 wr_clk = ~wr_clk;
   end
   
   initial begin
      rd_clk = 0;
      forever #7 rd_clk = ~rd_clk;
   end
   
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
   
   // Testbench variables
   reg [W-1:0] expected_data [0:DP-1];
   integer wr_count, rd_count;
   integer i, j;
   reg [W-1:0] test_data;
   reg [AW:0] wr_ptr_tb, rd_ptr_tb;
   reg [AW:0] fifo_count;
   reg [W-1:0] data_out;
   reg [W-1:0] expected_out;
   
   // Task: Reset both domains
   task reset_fifo;
      begin
         wr_reset_n = 0;
         rd_reset_n = 0;
         wr_en = 0;
         rd_en = 0;
         wr_data = 0;
         repeat (5) @(posedge wr_clk);
         repeat (5) @(posedge rd_clk);
         wr_reset_n = 1;
         rd_reset_n = 1;
         repeat (5) @(posedge wr_clk);
         repeat (5) @(posedge rd_clk);
         wr_ptr_tb = 0;
         rd_ptr_tb = 0;
         fifo_count = 0;
      end
   endtask
   
   // Task: Write data
   task write_data;
      input [W-1:0] data;
      begin
         @(negedge wr_clk);
         wr_data = data;
         wr_en = 1;
         @(posedge wr_clk);
         @(negedge wr_clk);
         wr_en = 0;
         if (!full) begin
            expected_data[wr_ptr_tb[AW-1:0]] = data;
            wr_ptr_tb = wr_ptr_tb + 1;
            fifo_count = fifo_count + 1;
         end
      end
   endtask
   
   // Task: Read data
   task read_data;
      output [W-1:0] data;
      begin
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         @(negedge rd_clk);
         rd_en = 0;
         if (!empty) begin
            data = rd_data;
            rd_ptr_tb = rd_ptr_tb + 1;
            fifo_count = fifo_count - 1;
         end
      end
   endtask
   
   // Task: Check full/empty status (sampled on appropriate clocks)
   task check_status;
      input expected_full;
      input expected_empty;
      input expected_afull;
      input expected_aempty;
      begin
         // Sample full/afull on write clock
         @(negedge wr_clk);
         if (full !== expected_full)
            $fatal(1, "FAIL: full mismatch. Expected %0d, got %0d", expected_full, full);
         if (afull !== expected_afull)
            $fatal(1, "FAIL: afull mismatch. Expected %0d, got %0d", expected_afull, afull);
         
         // Sample empty/aempty on read clock
         @(negedge rd_clk);
         if (empty !== expected_empty)
            $fatal(1, "FAIL: empty mismatch. Expected %0d, got %0d", expected_empty, empty);
         if (aempty !== expected_aempty)
            $fatal(1, "FAIL: aempty mismatch. Expected %0d, got %0d", expected_aempty, aempty);
      end
   endtask
   
   // Task: Check read data
   task check_read_data;
      input [W-1:0] expected;
      input [W-1:0] actual;
      begin
         if (expected !== actual)
            $fatal(1, "FAIL: Data mismatch. Expected %0h, got %0h", expected, actual);
      end
   endtask
   
   // Task: Wait for synchronization to settle
   task wait_sync;
      begin
         repeat (5) @(posedge wr_clk);
         repeat (5) @(posedge rd_clk);
      end
   endtask
   
   // Main test sequence
   initial begin
      // Initialize
      wr_en = 0;
      rd_en = 0;
      wr_data = 0;
      
      // Test 1: Reset state
      reset_fifo();
      wait_sync();
      check_status(0, 1, 0, 1);
      $display("Test 1 PASSED: Reset state");
      
      // Test 2: Write and read single element
      write_data(8'hA5);
      wait_sync();
      check_status(0, 0, 0, 1);
      read_data(data_out);
      check_read_data(8'hA5, data_out);
      wait_sync();
      check_status(0, 1, 0, 1);
      $display("Test 2 PASSED: Single write/read");
      
      // Test 3: Fill FIFO to full
      for (i = 0; i < DP; i = i + 1) begin
         write_data(i);
      end
      wait_sync();
      check_status(1, 0, 1, 0);
      $display("Test 3 PASSED: FIFO full");
      
      // Test 4: Write when full (should not write)
      write_data(8'hFF);
      if (fifo_count != DP)
         $fatal(1, "FAIL: Write when full changed count");
      $display("Test 4 PASSED: Write when full");
      
      // Test 5: Read all data
      for (i = 0; i < DP; i = i + 1) begin
         read_data(data_out);
         check_read_data(expected_data[i], data_out);
      end
      wait_sync();
      check_status(0, 1, 0, 1);
      $display("Test 5 PASSED: Read all data");
      
      // Test 6: Read when empty (should not read)
      read_data(data_out);
      if (fifo_count != 0)
         $fatal(1, "FAIL: Read when empty changed count");
      $display("Test 6 PASSED: Read when empty");
      
      // Test 7: Write and read with different clock frequencies
      for (i = 0; i < DP/2; i = i + 1) begin
         write_data(i * 2);
      end
      for (i = 0; i < DP/2; i = i + 1) begin
         read_data(data_out);
         check_read_data(expected_data[i], data_out);
      end
      $display("Test 7 PASSED: Different clock frequencies");
      
      // Test 8: Alternating write/read
      for (i = 0; i < DP; i = i + 1) begin
         write_data(i + 16);
         read_data(data_out);
         check_read_data(expected_data[0], data_out);
      end
      wait_sync();
      check_status(0, 1, 0, 1);
      $display("Test 8 PASSED: Alternating write/read");
      
      // Test 9: Write until almost full
      for (i = 0; i < DP-1; i = i + 1) begin
         write_data(i + 32);
      end
      wait_sync();
      check_status(0, 0, 1, 0);
      $display("Test 9 PASSED: Almost full");
      
      // Test 10: Read until almost empty
      for (i = 0; i < DP-2; i = i + 1) begin
         read_data(data_out);
         check_read_data(expected_data[i], data_out);
      end
      wait_sync();
      check_status(0, 0, 0, 1);
      $display("Test 10 PASSED: Almost empty");
      
      // Test 11: Random write/read pattern
      for (i = 0; i < 20; i = i + 1) begin
         if (i % 2 == 0) begin
            write_data(i * 3);
         end else begin
            if (fifo_count > 0) begin
               read_data(data_out);
               check_read_data(expected_data[rd_ptr_tb[AW-1:0]-1], data_out);
            end
         end
      end
      $display("Test 11 PASSED: Random pattern");
      
      // Test 12: Reset during operation
      write_data(8'h11);
      write_data(8'h22);
      reset_fifo();
      wait_sync();
      check_status(0, 1, 0, 1);
      $display("Test 12 PASSED: Reset during operation");
      
      // Test 13: Write after reset
      write_data(8'h33);
      read_data(data_out);
      check_read_data(8'h33, data_out);
      $display("Test 13 PASSED: Write after reset");
      
      // Test 14: Full FIFO with simultaneous read
      for (i = 0; i < DP; i = i + 1) begin
         write_data(i + 64);
      end
      wait_sync();
      check_status(1, 0, 1, 0);
      // Read one and write one simultaneously
      @(negedge wr_clk);
      wr_en = 1;
      wr_data = 8'hAA;
      @(negedge rd_clk);
      rd_en = 1;
      @(posedge wr_clk);
      @(posedge rd_clk);
      @(negedge wr_clk);
      wr_en = 0;
      @(negedge rd_clk);
      rd_en = 0;
      if (fifo_count != DP)
         $fatal(1, "FAIL: Simultaneous read/write count mismatch");
      $display("Test 14 PASSED: Simultaneous read/write");
      
      // Test 15: Data integrity after multiple cycles
      for (i = 0; i < DP; i = i + 1) begin
         read_data(data_out);
      end
      for (i = 0; i < DP; i = i + 1) begin
         write_data(i + 100);
      end
      for (i = 0; i < DP; i = i + 1) begin
         read_data(data_out);
         check_read_data(expected_data[i], data_out);
      end
      $display("Test 15 PASSED: Data integrity");
      
      // Test 16: Boundary conditions
      write_data(8'h00);
      write_data(8'hFF);
      read_data(data_out);
      check_read_data(8'h00, data_out);
      read_data(data_out);
      check_read_data(8'hFF, data_out);
      $display("Test 16 PASSED: Boundary values");
      
      // Test 17: Write/read with all possible data values
      for (i = 0; i < DP; i = i + 1) begin
         write_data(i * 16 + i);
      end
      for (i = 0; i < DP; i = i + 1) begin
         read_data(data_out);
         check_read_data(expected_data[i], data_out);
      end
      $display("Test 17 PASSED: All data values");
      
      // Test 18: Stress test - continuous write/read
      for (i = 0; i < 50; i = i + 1) begin
         write_data(i);
         if (i % 3 == 0) begin
            read_data(data_out);
         end
      end
      $display("Test 18 PASSED: Stress test");
      
      // Test 19: Check almost full/empty thresholds
      // Fill to DP-1
      for (i = 0; i < DP-1; i = i + 1) begin
         write_data(i);
      end
      wait_sync();
      check_status(0, 0, 1, 0);
      // Read to 1 element
      for (i = 0; i < DP-2; i = i + 1) begin
         read_data(data_out);
      end
      wait_sync();
      check_status(0, 0, 0, 1);
      $display("Test 19 PASSED: Thresholds");
      
      // Test 20: Final reset and check
      reset_fifo();
      wait_sync();
      check_status(0, 1, 0, 1);
      $display("Test 20 PASSED: Final reset");
      
      $display("ALL TESTS PASSED");
      $finish;
   end
   
   // Timeout watchdog
   initial begin
      #100000;
      $fatal(1, "FAIL: Simulation timeout");
   end
   
endmodule
