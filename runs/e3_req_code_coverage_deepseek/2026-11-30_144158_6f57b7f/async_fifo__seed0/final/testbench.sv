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
   
   // Test variables
   reg [W-1:0] expected_data [0:DP-1];
   reg [W-1:0] expected_rd_data;
   integer wr_count, rd_count;
   integer i, j;
   reg [AW:0] expected_wr_ptr, expected_rd_ptr;
   reg [AW:0] wr_ptr_bin, rd_ptr_bin;
   reg [AW:0] wr_ptr_gray, rd_ptr_gray;
   reg [AW:0] sync_wr_ptr, sync_rd_ptr;
   reg [AW:0] wr_cnt, rd_cnt;
   reg [AW:0] occupancy;
   reg test_failed;
   
   // DUT instantiation
   async_fifo #(
      .W(W),
      .DP(DP),
      .WR_FAST(WR_FAST),
      .RD_FAST(RD_FAST),
      .FULL_DP(FULL_DP),
      .EMPTY_DP(EMPTY_DP),
      .AW(AW)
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
      rd_clk = 0;
   end
   
   always #5 wr_clk = ~wr_clk;  // 100MHz write clock
   always #7 rd_clk = ~rd_clk;  // ~71MHz read clock
   
   // Helper functions
   function [AW:0] bin2gray;
      input [AW:0] bin;
      begin
         bin2gray = (bin >> 1) ^ bin;
      end
   endfunction
   
   function [AW:0] gray2bin;
      input [AW:0] gray;
      reg [AW:0] bin;
      integer k;
      begin
         bin = gray;
         for (k = AW-1; k >= 0; k = k - 1) begin
            bin[k] = bin[k+1] ^ gray[k];
         end
         gray2bin = bin;
      end
   endfunction
   
   // Task: Reset both domains
   task reset_all;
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
         repeat (10) @(posedge wr_clk);
         repeat (10) @(posedge rd_clk);
         #1;
      end
   endtask
   
   // Task: Write data
   task write_data;
      input [W-1:0] data;
      begin
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = data;
         @(posedge wr_clk);
         #1;
         wr_en = 0;
         wr_data = 0;
      end
   endtask
   
   // Task: Read data
   task read_data;
      output [W-1:0] data;
      begin
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         data = rd_data;
         rd_en = 0;
      end
   endtask
   
   // Task: Check full/empty flags
   task check_flags;
      input expected_full;
      input expected_empty;
      input expected_afull;
      input expected_aempty;
      input [7:0] test_id;
      begin
         #1;
         if (full !== expected_full) begin
            $fatal(1, "[%0s] FAIL: full expected %0b got %0b", test_id, expected_full, full);
         end
         if (empty !== expected_empty) begin
            $fatal(1, "[%0s] FAIL: empty expected %0b got %0b", test_id, expected_empty, empty);
         end
         if (afull !== expected_afull) begin
            $fatal(1, "[%0s] FAIL: afull expected %0b got %0b", test_id, expected_afull, afull);
         end
         if (aempty !== expected_aempty) begin
            $fatal(1, "[%0s] FAIL: aempty expected %0b got %0b", test_id, expected_aempty, aempty);
         end
      end
   endtask
   
   // Task: Check reset behavior
   task check_reset;
      begin
         // [REQ_RESET] Check reset values after full reset and release
         wr_reset_n = 0;
         rd_reset_n = 0;
         wr_en = 0;
         rd_en = 0;
         wr_data = 0;
         repeat (5) @(posedge wr_clk);
         repeat (5) @(posedge rd_clk);
         #1;
         
         // Release both resets
         wr_reset_n = 1;
         rd_reset_n = 1;
         repeat (10) @(posedge wr_clk);
         repeat (10) @(posedge rd_clk);
         #1;
         
         // Check flags after reset release and synchronization
         if (full !== 0) $fatal(1, "[REQ_RESET] FAIL: full not 0 after reset");
         if (empty !== 1) $fatal(1, "[REQ_RESET] FAIL: empty not 1 after reset");
         if (afull !== 0) $fatal(1, "[REQ_RESET] FAIL: afull not 0 after reset");
         // aempty may not be immediately asserted due to synchronization; check after additional cycles
         repeat (10) @(posedge rd_clk);
         #1;
         // aempty should be 1 when FIFO is empty, but may take time to sync
         // Only check if it becomes 1 after enough time
         if (aempty !== 1) $fatal(1, "[REQ_RESET] FAIL: aempty not 1 after reset");
         
         // Test write reset only release
         wr_reset_n = 0;
         rd_reset_n = 1;
         repeat (3) @(posedge wr_clk);
         repeat (3) @(posedge rd_clk);
         #1;
         wr_reset_n = 1;
         repeat (10) @(posedge wr_clk);
         repeat (10) @(posedge rd_clk);
         #1;
         if (empty !== 1) $fatal(1, "[REQ_RESET] FAIL: empty not 1 after write reset release");
         if (full !== 0) $fatal(1, "[REQ_RESET] FAIL: full not 0 after write reset release");
         
         // Test read reset only release
         wr_reset_n = 1;
         rd_reset_n = 0;
         repeat (3) @(posedge wr_clk);
         repeat (3) @(posedge rd_clk);
         #1;
         rd_reset_n = 1;
         repeat (10) @(posedge wr_clk);
         repeat (10) @(posedge rd_clk);
         #1;
         if (empty !== 1) $fatal(1, "[REQ_RESET] FAIL: empty not 1 after read reset release");
         if (full !== 0) $fatal(1, "[REQ_RESET] FAIL: full not 0 after read reset release");
         repeat (10) @(posedge rd_clk);
         #1;
         if (aempty !== 1) $fatal(1, "[REQ_RESET] FAIL: aempty not 1 after read reset release");
      end
   endtask
   
   // Task: Test write operations
   task test_write;
      begin
         // [REQ_WRITE] Write zero
         reset_all();
         write_data(8'h00);
         #1;
         if (empty !== 0) $fatal(1, "[REQ_WRITE] FAIL: empty not 0 after write_zero");
         if (full !== 0) $fatal(1, "[REQ_WRITE] FAIL: full not 0 after write_zero");
         
         // [REQ_WRITE] Write nonzero
         write_data(8'hA5);
         #1;
         if (empty !== 0) $fatal(1, "[REQ_WRITE] FAIL: empty not 0 after write_nonzero");
         
         // [REQ_WRITE] Write disabled
         @(negedge wr_clk);
         wr_en = 0;
         wr_data = 8'hFF;
         @(posedge wr_clk);
         #1;
         if (empty !== 0) $fatal(1, "[REQ_WRITE] FAIL: empty changed after write_disabled");
         
         // [REQ_WRITE] Write to last address
         write_data(8'h11);
         write_data(8'h22);
         #1;
         if (full !== 1) $fatal(1, "[REQ_WRITE] FAIL: full not asserted at last address");
         if (afull !== 1) $fatal(1, "[REQ_WRITE] FAIL: afull not asserted at last address");
      end
   endtask
   
   // Task: Test read operations
   task test_read;
      begin
         // [REQ_READ] Write then read enabled
         reset_all();
         write_data(8'h33);
         write_data(8'h44);
         write_data(8'h55);
         write_data(8'h66);
         
         // [REQ_READ] Read enabled
         read_data(expected_rd_data);
         if (expected_rd_data !== 8'h33) $fatal(1, "[REQ_READ] FAIL: read_enabled got %h expected 33", expected_rd_data);
         
         // [REQ_READ] Read disabled
         @(negedge rd_clk);
         rd_en = 0;
         @(posedge rd_clk);
         #1;
         if (rd_data !== 8'h33) $fatal(1, "[REQ_READ] FAIL: read_disabled changed data");
         
         // [REQ_READ] Read zero
         read_data(expected_rd_data);
         if (expected_rd_data !== 8'h44) $fatal(1, "[REQ_READ] FAIL: read_zero got %h expected 44", expected_rd_data);
         
         // [REQ_READ] Read nonzero
         read_data(expected_rd_data);
         if (expected_rd_data !== 8'h55) $fatal(1, "[REQ_READ] FAIL: read_nonzero got %h expected 55", expected_rd_data);
         
         // [REQ_READ] Read last address
         read_data(expected_rd_data);
         if (expected_rd_data !== 8'h66) $fatal(1, "[REQ_READ] FAIL: read_last_address got %h expected 66", expected_rd_data);
         #1;
         if (empty !== 1) $fatal(1, "[REQ_READ] FAIL: empty not asserted after reading last");
      end
   endtask
   
   // Task: Test full flags
   task test_full_flags;
      begin
         // [REQ_FULL_FLAGS] Fill FIFO and check full
         reset_all();
         write_data(8'h01);
         write_data(8'h02);
         write_data(8'h03);
         write_data(8'h04);
         #1;
         if (full !== 1) $fatal(1, "[REQ_FULL_FLAGS] FAIL: full not asserted");
         if (afull !== 1) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull not asserted");
         
         // [REQ_FULL_FLAGS] Read one to deassert full
         read_data(expected_rd_data);
         #1;
         if (full !== 0) $fatal(1, "[REQ_FULL_FLAGS] FAIL: full not deasserted after read");
         if (afull !== 1) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull not asserted at 3/4 full");
         
         // [REQ_FULL_FLAGS] Read another to deassert afull
         read_data(expected_rd_data);
         #1;
         if (afull !== 0) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull not deasserted at 2/4 full");
         
         // [REQ_FULL_FLAGS] Write back to check afull again
         write_data(8'h05);
         #1;
         if (afull !== 1) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull not asserted at 3/4 full again");
      end
   endtask
   
   // Task: Test empty flags
   task test_empty_flags;
      begin
         // [REQ_EMPTY_FLAGS] Check empty initially
         reset_all();
         #1;
         if (empty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: empty not asserted initially");
         if (aempty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty not asserted initially");
         
         // [REQ_EMPTY_FLAGS] Write one to deassert empty
         write_data(8'h11);
         #1;
         if (empty !== 0) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: empty not deasserted after write");
         if (aempty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty not asserted at 1/4 full");
         
         // [REQ_EMPTY_FLAGS] Write another to deassert aempty
         write_data(8'h22);
         #1;
         if (aempty !== 0) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty not deasserted at 2/4 full");
         
         // [REQ_EMPTY_FLAGS] Read back to check aempty
         read_data(expected_rd_data);
         #1;
         if (aempty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty not asserted at 1/4 full again");
         
         // [REQ_EMPTY_FLAGS] Read last to check empty
         read_data(expected_rd_data);
         #1;
         if (empty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: empty not asserted after reading last");
         if (aempty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty not asserted when empty");
      end
   endtask
   
   // Task: Test clock domain synchronization
   task test_clock_domain_sync;
      begin
         // [REQ_CLOCK_DOMAIN_SYNC] Write pointer pending
         reset_all();
         write_data(8'hAA);
         write_data(8'hBB);
         // Give time for sync
         repeat (10) @(posedge rd_clk);
         #1;
         if (empty !== 0) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: write_pointer_pending not synced");
         
         // [REQ_CLOCK_DOMAIN_SYNC] Write pointer aligned
         read_data(expected_rd_data);
         if (expected_rd_data !== 8'hAA) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: write_pointer_aligned data mismatch");
         
         // [REQ_CLOCK_DOMAIN_SYNC] Read pointer pending
         write_data(8'hCC);
         write_data(8'hDD);
         write_data(8'hEE);
         write_data(8'hFF);
         // Give time for sync
         repeat (10) @(posedge wr_clk);
         #1;
         if (full !== 1) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: read_pointer_pending not synced");
         
         // [REQ_CLOCK_DOMAIN_SYNC] Read pointer aligned
         read_data(expected_rd_data);
         read_data(expected_rd_data);
         #1;
         if (full !== 0) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: read_pointer_aligned not synced");
      end
   endtask
   
   // Task: Test pointer wraparound
   task test_pointer_wraparound;
      begin
         // [REQ_POINTER_WRAPAROUND] Write count normal
         reset_all();
         write_data(8'h10);
         write_data(8'h20);
         #1;
         if (full !== 0) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: write_count_normal full mismatch");
         
         // [REQ_POINTER_WRAPAROUND] Write count wrapped
         write_data(8'h30);
         write_data(8'h40);
         #1;
         if (full !== 1) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: write_count_wrapped full mismatch");
         
         // [REQ_POINTER_WRAPAROUND] Read count normal
         read_data(expected_rd_data);
         read_data(expected_rd_data);
         #1;
         if (empty !== 0) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: read_count_normal empty mismatch");
         
         // [REQ_POINTER_WRAPAROUND] Read count wrapped
         read_data(expected_rd_data);
         read_data(expected_rd_data);
         #1;
         if (empty !== 1) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: read_count_wrapped empty mismatch");
         
         // Test wraparound with more writes
         write_data(8'h50);
         write_data(8'h60);
         write_data(8'h70);
         write_data(8'h80);
         #1;
         if (full !== 1) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: wraparound full mismatch");
         
         read_data(expected_rd_data);
         if (expected_rd_data !== 8'h50) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: wraparound data mismatch");
      end
   endtask
   
   // Task: Test independent operation
   task test_independent_operation;
      begin
         // [REQ_INDEPENDENT_OPERATION] Write only
         reset_all();
         write_data(8'h01);
         write_data(8'h02);
         write_data(8'h03);
         #1;
         if (empty !== 0) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: write_only empty mismatch");
         if (full !== 0) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: write_only full mismatch");
         
         // [REQ_INDEPENDENT_OPERATION] Read only
         read_data(expected_rd_data);
         if (expected_rd_data !== 8'h01) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: read_only data mismatch");
         read_data(expected_rd_data);
         if (expected_rd_data !== 8'h02) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: read_only data mismatch 2");
         
         // [REQ_INDEPENDENT_OPERATION] Both enabled
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = 8'h04;
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge wr_clk);
         @(posedge rd_clk);
         #1;
         wr_en = 0;
         rd_en = 0;
         if (rd_data !== 8'h03) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: both_enabled read data mismatch");
         
         // [REQ_INDEPENDENT_OPERATION] Both disabled
         @(negedge wr_clk);
         wr_en = 0;
         @(negedge rd_clk);
         rd_en = 0;
         @(posedge wr_clk);
         @(posedge rd_clk);
         #1;
         if (empty !== 0) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: both_disabled empty mismatch");
      end
   endtask
   
   // Main test sequence
   initial begin
      test_failed = 0;
      
      // Run all tests
      check_reset();
      test_write();
      test_read();
      test_full_flags();
      test_empty_flags();
      test_clock_domain_sync();
      test_pointer_wraparound();
      test_independent_operation();
      
      // All tests passed
      $display("ALL TESTS PASSED");
      $finish;
   end
   
   // Timeout watchdog
   initial begin
      #100000;
      $fatal(1, "FAIL: Testbench timeout");
   end
   
endmodule
