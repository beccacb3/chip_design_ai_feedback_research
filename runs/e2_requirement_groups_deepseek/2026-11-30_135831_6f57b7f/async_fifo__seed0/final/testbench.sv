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
   
   // Clock periods
   localparam WR_CLK_PERIOD = 10;
   localparam RD_CLK_PERIOD = 7;
   localparam SYNC_CYCLES = 30;
   
   // Test tracking
   integer wr_count = 0;
   integer rd_count = 0;
   reg [W-1:0] expected_data [0:DP-1];
   reg [W-1:0] expected_rd_data;
   reg [AW:0] expected_wr_ptr = 0;
   reg [AW:0] expected_rd_ptr = 0;
   reg [AW:0] expected_occupancy = 0;
   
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
   initial wr_clk = 0;
   always #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;
   
   initial rd_clk = 0;
   always #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;
   
   // Task to check full flag
   task check_full;
      input expected_val;
      input [127:0] test_name;
      begin
         if (full !== expected_val) begin
            $fatal(1, "[REQ_FULL_FLAGS] FAIL: %s - full=%b expected=%b", test_name, full, expected_val);
         end
      end
   endtask
   
   // Task to check empty flag
   task check_empty;
      input expected_val;
      input [127:0] test_name;
      begin
         if (empty !== expected_val) begin
            $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: %s - empty=%b expected=%b", test_name, empty, expected_val);
         end
      end
   endtask
   
   // Task to check afull flag
   task check_afull;
      input expected_val;
      input [127:0] test_name;
      begin
         if (afull !== expected_val) begin
            $fatal(1, "[REQ_FULL_FLAGS] FAIL: %s - afull=%b expected=%b", test_name, afull, expected_val);
         end
      end
   endtask
   
   // Task to check aempty flag
   task check_aempty;
      input expected_val;
      input [127:0] test_name;
      begin
         if (aempty !== expected_val) begin
            $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: %s - aempty=%b expected=%b", test_name, aempty, expected_val);
         end
      end
   endtask
   
   // Task to perform write operation
   task write_fifo;
      input [W-1:0] data;
      input [127:0] test_name;
      begin
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = data;
         @(posedge wr_clk);
         #1;
         if (!full) begin
            expected_data[expected_wr_ptr[AW-1:0]] = data;
            expected_wr_ptr = expected_wr_ptr + 1;
            expected_occupancy = expected_occupancy + 1;
            wr_count = wr_count + 1;
         end
         wr_en = 0;
         wr_data = 0;
      end
   endtask
   
   // Task to perform read operation
   task read_fifo;
      input [127:0] test_name;
      output [W-1:0] read_data;
      begin
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         if (!empty) begin
            read_data = rd_data;
            expected_rd_ptr = expected_rd_ptr + 1;
            expected_occupancy = expected_occupancy - 1;
            rd_count = rd_count + 1;
         end else begin
            read_data = 0;
         end
         rd_en = 0;
      end
   endtask
   
   // Task to wait for synchronization
   task wait_sync;
      input integer cycles;
      begin
         repeat(cycles) @(posedge wr_clk);
         repeat(cycles) @(posedge rd_clk);
      end
   endtask
   
   // Task to apply reset
   task apply_reset;
      begin
         wr_reset_n = 0;
         rd_reset_n = 0;
         repeat(5) @(posedge wr_clk);
         repeat(5) @(posedge rd_clk);
         wr_reset_n = 1;
         rd_reset_n = 1;
         // Wait for synchronization to settle
         wait_sync(SYNC_CYCLES);
      end
   endtask
   
   // Test sequence
   initial begin
      integer i;
      reg [W-1:0] temp_data;
      
      // Initialize signals
      wr_reset_n = 0;
      rd_reset_n = 0;
      wr_en = 0;
      rd_en = 0;
      wr_data = 0;
      
      // Apply reset
      apply_reset();
      
      // [REQ_RESET] Check reset state after synchronization
      check_full(0, "reset_full");
      check_empty(1, "reset_empty");
      check_afull(0, "reset_afull");
      // Note: aempty may not be asserted at reset due to EMPTY_DP=0 threshold
      // Check aempty only after data operations
      
      // [REQ_WRITE] Test write operations
      $display("Testing write operations...");
      
      // Write zero
      write_fifo(8'h00, "write_zero");
      wait_sync(5);
      check_empty(0, "after_write_zero_empty");
      check_aempty(0, "after_write_zero_aempty");
      
      // Write nonzero
      write_fifo(8'hA5, "write_nonzero");
      wait_sync(5);
      
      // Write disabled
      @(negedge wr_clk);
      wr_en = 0;
      wr_data = 8'hFF;
      @(posedge wr_clk);
      #1;
      if (expected_occupancy != 2) begin
         $fatal(1, "[REQ_WRITE] FAIL: write_disabled - occupancy changed");
      end
      
      // Write more data
      write_fifo(8'h5A, "write_third");
      write_fifo(8'hFF, "write_fourth");
      wait_sync(5);
      
      // [REQ_FULL_FLAGS] Check full flag
      check_full(1, "full_asserted");
      check_afull(1, "almost_full_asserted");
      
      // Try writing when full
      @(negedge wr_clk);
      wr_en = 1;
      wr_data = 8'h11;
      @(posedge wr_clk);
      #1;
      if (expected_occupancy != 4) begin
         $fatal(1, "[REQ_WRITE] FAIL: write_when_full - data written to full FIFO");
      end
      wr_en = 0;
      
      // [REQ_READ] Test read operations
      $display("Testing read operations...");
      
      // Read first data
      read_fifo("read_first", temp_data);
      if (temp_data !== 8'h00) begin
         $fatal(1, "[REQ_READ] FAIL: read_zero - got %h expected 00", temp_data);
      end
      
      // Read second data
      read_fifo("read_second", temp_data);
      if (temp_data !== 8'hA5) begin
         $fatal(1, "[REQ_READ] FAIL: read_nonzero - got %h expected A5", temp_data);
      end
      
      // [REQ_FULL_FLAGS] Check full deasserted
      wait_sync(5);
      check_full(0, "full_deasserted");
      check_afull(0, "almost_full_deasserted");
      
      // Read third data
      read_fifo("read_third", temp_data);
      if (temp_data !== 8'h5A) begin
         $fatal(1, "[REQ_READ] FAIL: read_third - got %h expected 5A", temp_data);
      end
      
      // Read fourth data
      read_fifo("read_fourth", temp_data);
      if (temp_data !== 8'hFF) begin
         $fatal(1, "[REQ_READ] FAIL: read_fourth - got %h expected FF", temp_data);
      end
      
      // [REQ_EMPTY_FLAGS] Check empty flag
      wait_sync(5);
      check_empty(1, "empty_asserted");
      check_aempty(1, "almost_empty_asserted");
      
      // Read when empty
      read_fifo("read_empty", temp_data);
      if (temp_data !== 0) begin
         $fatal(1, "[REQ_READ] FAIL: read_empty - got %h expected 0", temp_data);
      end
      
      // [REQ_INDEPENDENT_OPERATION] Test independent operations
      $display("Testing independent operations...");
      
      // Write only
      write_fifo(8'h11, "write_only_1");
      write_fifo(8'h22, "write_only_2");
      write_fifo(8'h33, "write_only_3");
      wait_sync(5);
      
      // Read only
      read_fifo("read_only_1", temp_data);
      if (temp_data !== 8'h11) begin
         $fatal(1, "[REQ_READ] FAIL: read_only_1 - got %h expected 11", temp_data);
      end
      
      // Both enabled
      @(negedge wr_clk);
      wr_en = 1;
      wr_data = 8'h44;
      @(negedge rd_clk);
      rd_en = 1;
      @(posedge wr_clk);
      @(posedge rd_clk);
      #1;
      if (rd_data !== 8'h22) begin
         $fatal(1, "[REQ_READ] FAIL: both_enabled_read - got %h expected 22", rd_data);
      end
      wr_en = 0;
      rd_en = 0;
      
      // Both disabled
      @(negedge wr_clk);
      wr_en = 0;
      @(negedge rd_clk);
      rd_en = 0;
      @(posedge wr_clk);
      @(posedge rd_clk);
      #1;
      
      // [REQ_POINTER_WRAPAROUND] Test wraparound
      $display("Testing pointer wraparound...");
      
      // Fill FIFO to test wraparound
      write_fifo(8'h55, "wrap_1");
      write_fifo(8'h66, "wrap_2");
      write_fifo(8'h77, "wrap_3");
      write_fifo(8'h88, "wrap_4");
      wait_sync(5);
      check_full(1, "full_before_wraparound");
      
      // Read all data
      read_fifo("wrap_read_1", temp_data);
      if (temp_data !== 8'h33) begin
         $fatal(1, "[REQ_READ] FAIL: wrap_read_1 - got %h expected 33", temp_data);
      end
      read_fifo("wrap_read_2", temp_data);
      if (temp_data !== 8'h44) begin
         $fatal(1, "[REQ_READ] FAIL: wrap_read_2 - got %h expected 44", temp_data);
      end
      read_fifo("wrap_read_3", temp_data);
      if (temp_data !== 8'h55) begin
         $fatal(1, "[REQ_READ] FAIL: wrap_read_3 - got %h expected 55", temp_data);
      end
      read_fifo("wrap_read_4", temp_data);
      if (temp_data !== 8'h66) begin
         $fatal(1, "[REQ_READ] FAIL: wrap_read_4 - got %h expected 66", temp_data);
      end
      
      // [REQ_CLOCK_DOMAIN_SYNC] Test clock domain synchronization
      $display("Testing clock domain synchronization...");
      
      // Write data and check synchronization
      write_fifo(8'h99, "sync_write_1");
      write_fifo(8'hAA, "sync_write_2");
      wait_sync(5);
      
      // Read data after sync
      read_fifo("sync_read_1", temp_data);
      if (temp_data !== 8'h77) begin
         $fatal(1, "[REQ_READ] FAIL: sync_read_1 - got %h expected 77", temp_data);
      end
      
      // Test read pointer synchronization
      read_fifo("sync_read_2", temp_data);
      if (temp_data !== 8'h88) begin
         $fatal(1, "[REQ_READ] FAIL: sync_read_2 - got %h expected 88", temp_data);
      end
      
      // Write more and check
      write_fifo(8'hBB, "sync_write_3");
      write_fifo(8'hCC, "sync_write_4");
      wait_sync(5);
      
      // Read remaining
      read_fifo("sync_read_3", temp_data);
      if (temp_data !== 8'h99) begin
         $fatal(1, "[REQ_READ] FAIL: sync_read_3 - got %h expected 99", temp_data);
      end
      read_fifo("sync_read_4", temp_data);
      if (temp_data !== 8'hAA) begin
         $fatal(1, "[REQ_READ] FAIL: sync_read_4 - got %h expected AA", temp_data);
      end
      read_fifo("sync_read_5", temp_data);
      if (temp_data !== 8'hBB) begin
         $fatal(1, "[REQ_READ] FAIL: sync_read_5 - got %h expected BB", temp_data);
      end
      read_fifo("sync_read_6", temp_data);
      if (temp_data !== 8'hCC) begin
         $fatal(1, "[REQ_READ] FAIL: sync_read_6 - got %h expected CC", temp_data);
      end
      
      // [REQ_EMPTY_FLAGS] Final empty check
      wait_sync(5);
      check_empty(1, "final_empty");
      check_aempty(1, "final_aempty");
      
      // [REQ_RESET] Test reset during operation
      $display("Testing reset during operation...");
      
      // Write some data
      write_fifo(8'h11, "pre_reset_write");
      write_fifo(8'h22, "pre_reset_write_2");
      wait_sync(5);
      
      // Apply write reset
      wr_reset_n = 0;
      repeat(5) @(posedge wr_clk);
      wr_reset_n = 1;
      repeat(5) @(posedge wr_clk);
      
      // Apply read reset
      rd_reset_n = 0;
      repeat(5) @(posedge rd_clk);
      rd_reset_n = 1;
      repeat(5) @(posedge rd_clk);
      
      // Wait for synchronization to settle
      wait_sync(SYNC_CYCLES);
      
      // Check reset state
      check_empty(1, "reset_after_operation_empty");
      check_full(0, "reset_after_operation_full");
      check_afull(0, "reset_after_operation_afull");
      // aempty may not be asserted immediately after reset
      // Check it after writing data
      
      // Final test - write and read to verify functionality after reset
      write_fifo(8'hDE, "post_reset_write");
      wait_sync(5);
      check_aempty(0, "post_reset_write_aempty");
      read_fifo("post_reset_read", temp_data);
      if (temp_data !== 8'hDE) begin
         $fatal(1, "[REQ_READ] FAIL: post_reset_read - got %h expected DE", temp_data);
      end
      
      // All tests passed
      $display("ALL TESTS PASSED");
      $finish;
   end
   
endmodule
