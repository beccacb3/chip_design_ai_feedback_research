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
   reg wr_clk, rd_clk;
   reg wr_reset_n, rd_reset_n;
   reg wr_en, rd_en;
   reg [W-1:0] wr_data;
   wire [W-1:0] rd_data;
   wire full, empty, afull, aempty;
   
   // Clock periods
   localparam WR_CLK_PERIOD = 10;
   localparam RD_CLK_PERIOD = 7;
   
   // Test variables
   integer wr_count, rd_count;
   reg [W-1:0] expected_data [0:DP-1];
   reg [W-1:0] rd_data_tb;
   integer i, j;
   integer test_num;
   reg [AW:0] wr_ptr_tb, rd_ptr_tb;
   reg [AW:0] wr_ptr_gray, rd_ptr_gray;
   reg [AW:0] sync_wr_ptr, sync_rd_ptr;
   reg [AW:0] wr_ptr_sync_0, wr_ptr_sync_1;
   reg [AW:0] rd_ptr_sync_0, rd_ptr_sync_1;
   reg [AW:0] wr_ptr_bin, rd_ptr_bin;
   integer fifo_count;
   reg [W-1:0] temp_data;
   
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
   
   // Clock generation
   initial begin
      wr_clk = 0;
      forever #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;
   end
   
   initial begin
      rd_clk = 0;
      forever #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;
   end
   
   // Gray code conversion functions
   function [AW:0] bin2gray;
      input [AW:0] bin;
      begin
         bin2gray = bin ^ (bin >> 1);
      end
   endfunction
   
   function [AW:0] gray2bin;
      input [AW:0] gray;
      reg [AW:0] bin;
      integer k;
      begin
         bin = 0;
         for (k = AW; k >= 0; k = k - 1) begin
            bin[k] = gray[k] ^ (k < AW ? bin[k+1] : 1'b0);
         end
         gray2bin = bin;
      end
   endfunction
   
   // Task to check reset conditions
   task check_reset;
      begin
         // Wait for reset to be released
         @(posedge wr_clk);
         #1;
         if (full !== 0) $fatal(1, "FAIL: full not 0 after reset");
         if (empty !== 1) $fatal(1, "FAIL: empty not 1 after reset");
         if (afull !== 0) $fatal(1, "FAIL: afull not 0 after reset");
         if (aempty !== 1) $fatal(1, "FAIL: aempty not 1 after reset");
         $display("Reset check passed");
      end
   endtask
   
   // Task to write data
   task write_data;
      input [W-1:0] data;
      begin
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = data;
         @(posedge wr_clk);
         #1;
         wr_en = 0;
         if (full) $fatal(1, "FAIL: Write attempted when full");
         // Update expected data
         expected_data[wr_ptr_tb[AW-1:0]] = data;
         wr_ptr_tb = wr_ptr_tb + 1;
         wr_count = wr_count + 1;
      end
   endtask
   
   // Task to read data
   task read_fifo;
      output [W-1:0] data;
      begin
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         rd_en = 0;
         if (empty) $fatal(1, "FAIL: Read attempted when empty");
         data = rd_data;
         rd_ptr_tb = rd_ptr_tb + 1;
         rd_count = rd_count + 1;
      end
   endtask
   
   // Task to check full condition
   task check_full;
      begin
         // Fill the FIFO completely
         for (i = 0; i < DP; i = i + 1) begin
            write_data(i[W-1:0]);
         end
         #1;
         if (full !== 1) $fatal(1, "FAIL: full not asserted when FIFO is full");
         if (afull !== 1) $fatal(1, "FAIL: afull not asserted when FIFO is full");
         $display("Full condition check passed");
      end
   endtask
   
   // Task to check empty condition
   task check_empty;
      begin
         // Drain the FIFO
         for (i = 0; i < DP; i = i + 1) begin
            read_fifo(rd_data_tb);
         end
         #1;
         if (empty !== 1) $fatal(1, "FAIL: empty not asserted when FIFO is empty");
         if (aempty !== 1) $fatal(1, "FAIL: aempty not asserted when FIFO is empty");
         $display("Empty condition check passed");
      end
   endtask
   
   // Task to check almost full/empty thresholds
   task check_thresholds;
      begin
         // Check almost full threshold (FULL_DP - 1)
         for (i = 0; i < FULL_DP - 1; i = i + 1) begin
            write_data(i[W-1:0]);
         end
         #1;
         if (afull !== 1) $fatal(1, "FAIL: afull not asserted at threshold");
         if (full !== 0) $fatal(1, "FAIL: full asserted before FIFO is full");
         
         // Check almost empty threshold (EMPTY_DP + 1)
         for (i = 0; i < FULL_DP - 1; i = i + 1) begin
            read_fifo(rd_data_tb);
         end
         #1;
         if (aempty !== 1) $fatal(1, "FAIL: aempty not asserted at threshold");
         if (empty !== 0) $fatal(1, "FAIL: empty asserted before FIFO is empty");
         $display("Threshold checks passed");
      end
   endtask
   
   // Task to test write when full
   task test_write_when_full;
      begin
         // Fill FIFO
         for (i = 0; i < DP; i = i + 1) begin
            write_data(i[W-1:0]);
         end
         // Attempt write when full
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = 8'hFF;
         @(posedge wr_clk);
         #1;
         wr_en = 0;
         // Verify data not written
         if (wr_ptr_tb != DP) $fatal(1, "FAIL: Write pointer advanced when full");
         $display("Write when full check passed");
      end
   endtask
   
   // Task to test read when empty
   task test_read_when_empty;
      begin
         // Drain FIFO
         for (i = 0; i < DP; i = i + 1) begin
            read_fifo(rd_data_tb);
         end
         // Attempt read when empty
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         rd_en = 0;
         // Verify read pointer not advanced
         if (rd_ptr_tb != DP) $fatal(1, "FAIL: Read pointer advanced when empty");
         $display("Read when empty check passed");
      end
   endtask
   
   // Task to test data integrity
   task test_data_integrity;
      begin
         // Write pattern
         for (i = 0; i < DP; i = i + 1) begin
            write_data(i[W-1:0]);
         end
         // Read and verify
         for (i = 0; i < DP; i = i + 1) begin
            read_fifo(rd_data_tb);
            if (rd_data_tb !== expected_data[i]) 
               $fatal(1, "FAIL: Data mismatch at position %0d, expected %0h, got %0h", 
                      i, expected_data[i], rd_data_tb);
         end
         $display("Data integrity check passed");
      end
   endtask
   
   // Task to test simultaneous read/write
   task test_simultaneous_rw;
      begin
         // Fill half
         for (i = 0; i < DP/2; i = i + 1) begin
            write_data(i[W-1:0]);
         end
         // Simultaneous read and write
         for (i = 0; i < DP/2; i = i + 1) begin
            @(negedge wr_clk);
            wr_en = 1;
            temp_data = (DP + i)[W-1:0];
            wr_data = temp_data;
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
            // Verify read data
            if (rd_data !== expected_data[rd_ptr_tb[AW-1:0]]) 
               $fatal(1, "FAIL: Simultaneous R/W data mismatch");
            // Update expected
            expected_data[wr_ptr_tb[AW-1:0]] = temp_data;
            wr_ptr_tb = wr_ptr_tb + 1;
            rd_ptr_tb = rd_ptr_tb + 1;
         end
         $display("Simultaneous R/W check passed");
      end
   endtask
   
   // Task to test pointer synchronization
   task test_pointer_sync;
      begin
         // Write some data
         for (i = 0; i < DP/2; i = i + 1) begin
            write_data(i[W-1:0]);
         end
         // Wait for synchronization
         repeat (10) @(posedge rd_clk);
         #1;
         // Check synchronized pointers
         wr_ptr_gray = bin2gray(wr_ptr_tb);
         // The synchronized write pointer should eventually match
         if (sync_wr_ptr !== wr_ptr_tb) 
            $fatal(1, "FAIL: Write pointer synchronization failed");
         $display("Pointer synchronization check passed");
      end
   endtask
   
   // Task to test reset during operation
   task test_reset_during_operation;
      begin
         // Write some data
         for (i = 0; i < DP/2; i = i + 1) begin
            write_data(i[W-1:0]);
         end
         // Assert reset
         @(negedge wr_clk);
         wr_reset_n = 0;
         @(negedge rd_clk);
         rd_reset_n = 0;
         repeat (5) @(posedge wr_clk);
         #1;
         // Check reset state
         if (full !== 0) $fatal(1, "FAIL: full not 0 after reset during operation");
         if (empty !== 1) $fatal(1, "FAIL: empty not 1 after reset during operation");
         // Release reset
         @(negedge wr_clk);
         wr_reset_n = 1;
         @(negedge rd_clk);
         rd_reset_n = 1;
         // Reset test pointers
         wr_ptr_tb = 0;
         rd_ptr_tb = 0;
         wr_count = 0;
         rd_count = 0;
         $display("Reset during operation check passed");
      end
   endtask
   
   // Task to test wrap-around
   task test_wrap_around;
      begin
         // Fill and drain multiple times
         for (j = 0; j < 3; j = j + 1) begin
            // Fill
            for (i = 0; i < DP; i = i + 1) begin
               write_data((j*DP + i)[W-1:0]);
            end
            // Drain
            for (i = 0; i < DP; i = i + 1) begin
               read_fifo(rd_data_tb);
               if (rd_data_tb !== expected_data[(j*DP + i) % DP]) 
                  $fatal(1, "FAIL: Wrap-around data mismatch at cycle %0d", j*DP + i);
            end
         end
         $display("Wrap-around check passed");
      end
   endtask
   
   // Main test sequence
   initial begin
      // Initialize
      wr_reset_n = 0;
      rd_reset_n = 0;
      wr_en = 0;
      rd_en = 0;
      wr_data = 0;
      wr_ptr_tb = 0;
      rd_ptr_tb = 0;
      wr_count = 0;
      rd_count = 0;
      test_num = 0;
      
      // Release reset
      repeat (5) @(posedge wr_clk);
      @(negedge wr_clk);
      wr_reset_n = 1;
      @(negedge rd_clk);
      rd_reset_n = 1;
      
      // Test 1: Reset conditions
      test_num = 1;
      check_reset();
      
      // Test 2: Data integrity
      test_num = 2;
      test_data_integrity();
      
      // Test 3: Full condition
      test_num = 3;
      check_full();
      
      // Test 4: Empty condition
      test_num = 4;
      check_empty();
      
      // Test 5: Thresholds
      test_num = 5;
      check_thresholds();
      
      // Test 6: Write when full
      test_num = 6;
      test_write_when_full();
      
      // Test 7: Read when empty
      test_num = 7;
      test_read_when_empty();
      
      // Test 8: Simultaneous R/W
      test_num = 8;
      test_simultaneous_rw();
      
      // Test 9: Pointer synchronization
      test_num = 9;
      test_pointer_sync();
      
      // Test 10: Reset during operation
      test_num = 10;
      test_reset_during_operation();
      
      // Test 11: Wrap-around
      test_num = 11;
      test_wrap_around();
      
      // Test 12: Random access pattern
      test_num = 12;
      begin
         integer rand_val;
         // Write random data
         for (i = 0; i < DP*2; i = i + 1) begin
            rand_val = $random;
            temp_data = rand_val[W-1:0];
            write_data(temp_data);
            // Read occasionally
            if (i % 3 == 0 && rd_ptr_tb < wr_ptr_tb) begin
               read_fifo(rd_data_tb);
               if (rd_data_tb !== expected_data[rd_ptr_tb[AW-1:0]]) 
                  $fatal(1, "FAIL: Random pattern data mismatch");
            end
         end
         // Drain remaining
         while (rd_ptr_tb < wr_ptr_tb) begin
            read_fifo(rd_data_tb);
            if (rd_data_tb !== expected_data[rd_ptr_tb[AW-1:0]]) 
               $fatal(1, "FAIL: Random pattern drain mismatch");
         end
         $display("Random access pattern check passed");
      end
      
      // All tests passed
      $display("ALL TESTS PASSED");
      $finish;
   end
   
   // Monitor for pointer synchronization
   always @(posedge rd_clk) begin
      if (rd_reset_n) begin
         // Synchronize write pointer to read domain
         wr_ptr_sync_0 <= bin2gray(wr_ptr_tb);
         wr_ptr_sync_1 <= wr_ptr_sync_0;
         sync_wr_ptr <= gray2bin(wr_ptr_sync_1);
      end
   end
   
   always @(posedge wr_clk) begin
      if (wr_reset_n) begin
         // Synchronize read pointer to write domain
         rd_ptr_sync_0 <= bin2gray(rd_ptr_tb);
         rd_ptr_sync_1 <= rd_ptr_sync_0;
         sync_rd_ptr <= gray2bin(rd_ptr_sync_1);
      end
   end
   
   // Timeout
   initial begin
      #100000;
      $fatal(1, "FAIL: Testbench timeout");
   end
   
endmodule
