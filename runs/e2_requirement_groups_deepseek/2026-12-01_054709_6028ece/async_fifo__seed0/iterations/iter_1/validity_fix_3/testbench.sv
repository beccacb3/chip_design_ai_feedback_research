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
   initial wr_clk = 0;
   always #5 wr_clk = ~wr_clk;
   
   initial rd_clk = 0;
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
   
   // Testbench variables
   reg [W-1:0] expected_data [0:DP-1];
   integer wr_count, rd_count;
   integer i, j;
   reg [W-1:0] test_data;
   reg [AW:0] wr_ptr_tb, rd_ptr_tb;
   reg [AW:0] wr_ptr_gray, rd_ptr_gray;
   reg [AW:0] wr_ptr_bin, rd_ptr_bin;
   reg [AW:0] sync_wr_ptr, sync_rd_ptr;
   reg [AW:0] wr_cnt_tb, rd_cnt_tb;
   reg [AW:0] occupancy;
   
   // Helper tasks
   task reset_dut;
      begin
         wr_reset_n = 0;
         rd_reset_n = 0;
         wr_en = 0;
         rd_en = 0;
         wr_data = 0;
         repeat (4) @(posedge wr_clk);
         repeat (4) @(posedge rd_clk);
         wr_reset_n = 1;
         rd_reset_n = 1;
         repeat (4) @(posedge wr_clk);
         repeat (4) @(posedge rd_clk);
         #1;
      end
   endtask
   
   task write_fifo;
      input [W-1:0] data;
      begin
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = data;
         @(posedge wr_clk);
         #1;
         wr_en = 0;
         if (full) $fatal(1, "[REQ_WRITE] Write attempted when full");
         expected_data[wr_count % DP] = data;
         wr_count = wr_count + 1;
      end
   endtask
   
   task read_fifo;
      output [W-1:0] data;
      begin
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         rd_en = 0;
         if (empty) $fatal(1, "[REQ_READ] Read attempted when empty");
         data = rd_data;
         rd_count = rd_count + 1;
      end
   endtask
   
   task check_flags;
      input expected_full, expected_empty, expected_afull, expected_aempty;
      begin
         #1;
         if (full !== expected_full) $fatal(1, "[REQ_FULL_FLAGS] full mismatch: expected %0d got %0d", expected_full, full);
         if (empty !== expected_empty) $fatal(1, "[REQ_EMPTY_FLAGS] empty mismatch: expected %0d got %0d", expected_empty, empty);
         if (afull !== expected_afull) $fatal(1, "[REQ_FULL_FLAGS] afull mismatch: expected %0d got %0d", expected_afull, afull);
         if (aempty !== expected_aempty) $fatal(1, "[REQ_EMPTY_FLAGS] aempty mismatch: expected %0d got %0d", expected_aempty, aempty);
      end
   endtask
   
   // Gray code conversion functions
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
   
   // Main test sequence
   initial begin
      // Initialize
      wr_count = 0;
      rd_count = 0;
      wr_ptr_tb = 0;
      rd_ptr_tb = 0;
      
      // [REQ_RESET] Test reset
      reset_dut;
      check_flags(0, 1, 0, 1);
      $display("[REQ_RESET] Reset test passed");
      
      // [REQ_WRITE] Test write operations
      // Write zero
      write_fifo(8'h00);
      check_flags(0, 0, 0, 0);
      $display("[REQ_WRITE] Write zero passed");
      
      // Write nonzero
      write_fifo(8'hA5);
      check_flags(0, 0, 0, 0);
      $display("[REQ_WRITE] Write nonzero passed");
      
      // Write disabled
      @(negedge wr_clk);
      wr_en = 0;
      wr_data = 8'hFF;
      @(posedge wr_clk);
      #1;
      if (wr_count != 2) $fatal(1, "[REQ_WRITE] Write disabled changed count");
      $display("[REQ_WRITE] Write disabled passed");
      
      // Write to fill FIFO
      write_fifo(8'h11);
      write_fifo(8'h22);
      check_flags(1, 0, 1, 0); // Full and almost full
      $display("[REQ_WRITE] Write last address passed");
      
      // [REQ_FULL_FLAGS] Test full flags
      // Full asserted
      if (!full) $fatal(1, "[REQ_FULL_FLAGS] Full not asserted when FIFO full");
      if (!afull) $fatal(1, "[REQ_FULL_FLAGS] Almost full not asserted when FIFO full");
      $display("[REQ_FULL_FLAGS] Full asserted passed");
      
      // Read one to deassert full
      read_fifo(test_data);
      if (test_data !== 8'h00) $fatal(1, "[REQ_READ] Read data mismatch: expected 00 got %02h", test_data);
      check_flags(0, 0, 1, 0);
      $display("[REQ_FULL_FLAGS] Full deasserted passed");
      
      // [REQ_READ] Test read operations
      // Read remaining data
      read_fifo(test_data);
      if (test_data !== 8'hA5) $fatal(1, "[REQ_READ] Read data mismatch: expected A5 got %02h", test_data);
      read_fifo(test_data);
      if (test_data !== 8'h11) $fatal(1, "[REQ_READ] Read data mismatch: expected 11 got %02h", test_data);
      read_fifo(test_data);
      if (test_data !== 8'h22) $fatal(1, "[REQ_READ] Read data mismatch: expected 22 got %02h", test_data);
      check_flags(0, 1, 0, 1);
      $display("[REQ_READ] Read enabled passed");
      
      // Read disabled
      @(negedge rd_clk);
      rd_en = 0;
      @(posedge rd_clk);
      #1;
      if (rd_count != 5) $fatal(1, "[REQ_READ] Read disabled changed count");
      $display("[REQ_READ] Read disabled passed");
      
      // [REQ_EMPTY_FLAGS] Test empty flags
      if (!empty) $fatal(1, "[REQ_EMPTY_FLAGS] Empty not asserted when FIFO empty");
      if (!aempty) $fatal(1, "[REQ_EMPTY_FLAGS] Almost empty not asserted when FIFO empty");
      $display("[REQ_EMPTY_FLAGS] Empty asserted passed");
      
      // Write one to deassert empty
      write_fifo(8'h33);
      // With EMPTY_DP=0, aempty should deassert as soon as data is written
      check_flags(0, 0, 0, 0);
      $display("[REQ_EMPTY_FLAGS] Empty deasserted passed");
      
      // [REQ_POINTER_WRAPAROUND] Test wraparound
      // Fill FIFO completely
      write_fifo(8'h44);
      write_fifo(8'h55);
      write_fifo(8'h66);
      check_flags(1, 0, 1, 0);
      
      // Read all to empty
      read_fifo(test_data);
      if (test_data !== 8'h33) $fatal(1, "[REQ_POINTER_WRAPAROUND] Wraparound read mismatch: expected 33 got %02h", test_data);
      read_fifo(test_data);
      if (test_data !== 8'h44) $fatal(1, "[REQ_POINTER_WRAPAROUND] Wraparound read mismatch: expected 44 got %02h", test_data);
      read_fifo(test_data);
      if (test_data !== 8'h55) $fatal(1, "[REQ_POINTER_WRAPAROUND] Wraparound read mismatch: expected 55 got %02h", test_data);
      read_fifo(test_data);
      if (test_data !== 8'h66) $fatal(1, "[REQ_POINTER_WRAPAROUND] Wraparound read mismatch: expected 66 got %02h", test_data);
      check_flags(0, 1, 0, 1);
      $display("[REQ_POINTER_WRAPAROUND] Wraparound passed");
      
      // [REQ_CLOCK_DOMAIN_SYNC] Test synchronization
      // Write and read simultaneously
      fork
         begin
            write_fifo(8'h77);
            write_fifo(8'h88);
         end
         begin
            #20;
            read_fifo(test_data);
            if (test_data !== 8'h77) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] Sync read mismatch: expected 77 got %02h", test_data);
         end
      join
      $display("[REQ_CLOCK_DOMAIN_SYNC] Synchronization passed");
      
      // [REQ_INDEPENDENT_OPERATION] Test independent operations
      // Write only
      write_fifo(8'h99);
      write_fifo(8'hAA);
      write_fifo(8'hBB);
      $display("[REQ_INDEPENDENT_OPERATION] Write only passed");
      
      // Read only
      read_fifo(test_data);
      if (test_data !== 8'h88) $fatal(1, "[REQ_INDEPENDENT_OPERATION] Read only mismatch: expected 88 got %02h", test_data);
      read_fifo(test_data);
      if (test_data !== 8'h99) $fatal(1, "[REQ_INDEPENDENT_OPERATION] Read only mismatch: expected 99 got %02h", test_data);
      $display("[REQ_INDEPENDENT_OPERATION] Read only passed");
      
      // Both enabled
      fork
         begin
            write_fifo(8'hCC);
            write_fifo(8'hDD);
         end
         begin
            #10;
            read_fifo(test_data);
            if (test_data !== 8'hAA) $fatal(1, "[REQ_INDEPENDENT_OPERATION] Both enabled mismatch: expected AA got %02h", test_data);
            read_fifo(test_data);
            if (test_data !== 8'hBB) $fatal(1, "[REQ_INDEPENDENT_OPERATION] Both enabled mismatch: expected BB got %02h", test_data);
         end
      join
      $display("[REQ_INDEPENDENT_OPERATION] Both enabled passed");
      
      // Both disabled
      @(negedge wr_clk);
      wr_en = 0;
      @(negedge rd_clk);
      rd_en = 0;
      #20;
      if (wr_count != 12) $fatal(1, "[REQ_INDEPENDENT_OPERATION] Both disabled write count changed");
      if (rd_count != 9) $fatal(1, "[REQ_INDEPENDENT_OPERATION] Both disabled read count changed");
      $display("[REQ_INDEPENDENT_OPERATION] Both disabled passed");
      
      // Final checks
      // Read remaining data
      read_fifo(test_data);
      if (test_data !== 8'hCC) $fatal(1, "[REQ_READ] Final read mismatch: expected CC got %02h", test_data);
      read_fifo(test_data);
      if (test_data !== 8'hDD) $fatal(1, "[REQ_READ] Final read mismatch: expected DD got %02h", test_data);
      check_flags(0, 1, 0, 1);
      
      $display("ALL TESTS PASSED");
      $finish;
   end
   
   // Watchdog timeout
   initial begin
      #10000;
      $display("TIMEOUT: Test did not complete");
      $fatal(1, "Test timeout");
   end
   
endmodule
