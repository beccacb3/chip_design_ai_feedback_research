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
   logic wr_clk = 0;
   logic wr_reset_n = 0;
   logic wr_en = 0;
   logic [W-1:0] wr_data = 0;
   logic full, afull;
   logic rd_clk = 0;
   logic rd_reset_n = 0;
   logic rd_en = 0;
   logic empty, aempty;
   logic [W-1:0] rd_data;
   
   // Test variables
   logic [W-1:0] expected_data [0:DP-1];
   int write_count = 0;
   int read_count = 0;
   int wr_ptr = 0;
   int rd_ptr = 0;
   int occupancy = 0;
   logic [W-1:0] mem_model [0:DP-1];
   logic [W-1:0] read_val;
   
   // Clock generation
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
   
   // Task: Reset write domain
   task reset_write_domain;
      wr_reset_n = 0;
      repeat (10) @(negedge wr_clk);
      wr_reset_n = 1;
      repeat (10) @(negedge wr_clk);
   endtask
   
   // Task: Reset read domain
   task reset_read_domain;
      rd_reset_n = 0;
      repeat (10) @(negedge rd_clk);
      rd_reset_n = 1;
      repeat (10) @(negedge rd_clk);
   endtask
   
   // Task: Write data
   task write_data(input [W-1:0] data);
      @(negedge wr_clk);
      wr_en = 1;
      wr_data = data;
      @(negedge wr_clk);
      wr_en = 0;
      if (!full) begin
         mem_model[wr_ptr] = data;
         wr_ptr = (wr_ptr + 1) % DP;
         occupancy = occupancy + 1;
      end
   endtask
   
   // Task: Read data
   task read_data(output [W-1:0] data);
      @(negedge rd_clk);
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
      if (!empty) begin
         data = mem_model[rd_ptr];
         rd_ptr = (rd_ptr + 1) % DP;
         occupancy = occupancy - 1;
      end else begin
         data = 0;
      end
   endtask
   
   // Task: Check full flag
   task check_full(input logic expected);
      if (full !== expected) begin
         $fatal(1, "[REQ_FULL_FLAGS] FAIL: full expected %0d, got %0d", expected, full);
      end
   endtask
   
   // Task: Check empty flag
   task check_empty(input logic expected);
      if (empty !== expected) begin
         $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: empty expected %0d, got %0d", expected, empty);
      end
   endtask
   
   // Task: Check afull flag
   task check_afull(input logic expected);
      if (afull !== expected) begin
         $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull expected %0d, got %0d", expected, afull);
      end
   endtask
   
   // Task: Check aempty flag
   task check_aempty(input logic expected);
      if (aempty !== expected) begin
         $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty expected %0d, got %0d", expected, aempty);
      end
   endtask
   
   // Task: Check read data
   task check_read_data(input [W-1:0] expected);
      if (rd_data !== expected) begin
         $fatal(1, "[REQ_READ] FAIL: rd_data expected %0d, got %0d", expected, rd_data);
      end
   endtask
   
   // Task: Wait for synchronization with extended delay
   task wait_sync;
      repeat (100) @(posedge wr_clk);
      repeat (100) @(posedge rd_clk);
      #200;
   endtask
   
   // Task: Wait for pointer synchronization to settle
   task wait_pointer_sync;
      repeat (100) @(posedge wr_clk);
      repeat (100) @(posedge rd_clk);
      #200;
   endtask
   
   // Task: Wait for reset to fully propagate
   task wait_reset_settle;
      repeat (200) @(posedge wr_clk);
      repeat (200) @(posedge rd_clk);
      #400;
   endtask
   
   // Main test sequence
   initial begin
      // Initialize
      wr_en = 0;
      rd_en = 0;
      wr_data = 0;
      
      // [REQ_RESET] Test reset behavior
      $display("Testing reset behavior...");
      reset_write_domain();
      reset_read_domain();
      wait_reset_settle();
      
      // Check reset values after synchronization
      check_empty(1);
      check_full(0);
      check_aempty(1);
      check_afull(0);
      
      // [REQ_WRITE] Test write operations
      $display("Testing write operations...");
      
      // Write zero
      write_data(8'h00);
      wait_pointer_sync();
      check_empty(0);
      check_aempty(0);
      
      // Write nonzero
      write_data(8'hA5);
      wait_pointer_sync();
      
      // Write disabled
      @(negedge wr_clk);
      wr_en = 0;
      wr_data = 8'hFF;
      @(negedge wr_clk);
      wait_pointer_sync();
      
      // Write more data
      write_data(8'h5A);
      write_data(8'hFF);
      wait_pointer_sync();
      
      // Check almost full
      check_afull(1);
      
      // Write last address
      write_data(8'h01);
      wait_pointer_sync();
      
      // Check full
      check_full(1);
      check_afull(1);
      
      // [REQ_READ] Test read operations
      $display("Testing read operations...");
      
      // Read enabled
      read_data(read_val);
      wait_pointer_sync();
      check_read_data(8'h00);
      check_full(0);
      
      // Read disabled
      @(negedge rd_clk);
      rd_en = 0;
      @(negedge rd_clk);
      wait_pointer_sync();
      
      // Read more
      read_data(read_val);
      wait_pointer_sync();
      check_read_data(8'hA5);
      
      read_data(read_val);
      wait_pointer_sync();
      check_read_data(8'h5A);
      
      read_data(read_val);
      wait_pointer_sync();
      check_read_data(8'hFF);
      
      read_data(read_val);
      wait_pointer_sync();
      check_read_data(8'h01);
      
      // Check empty
      check_empty(1);
      check_aempty(1);
      
      // [REQ_FULL_FLAGS] Test full flag deassertion
      $display("Testing full flag deassertion...");
      write_data(8'h11);
      write_data(8'h22);
      write_data(8'h33);
      write_data(8'h44);
      wait_pointer_sync();
      check_full(1);
      
      read_data(read_val);
      wait_pointer_sync();
      check_full(0);
      check_afull(1);
      
      read_data(read_val);
      wait_pointer_sync();
      check_afull(0);
      
      // [REQ_EMPTY_FLAGS] Test empty flag deassertion
      $display("Testing empty flag deassertion...");
      read_data(read_val);
      read_data(read_val);
      wait_pointer_sync();
      check_empty(1);
      check_aempty(1);
      
      write_data(8'h55);
      wait_pointer_sync();
      check_empty(0);
      check_aempty(0);
      
      // [REQ_POINTER_WRAPAROUND] Test wraparound
      $display("Testing pointer wraparound...");
      // Fill FIFO
      write_data(8'h66);
      write_data(8'h77);
      write_data(8'h88);
      write_data(8'h99);
      wait_pointer_sync();
      check_full(1);
      
      // Read all
      read_data(read_val);
      check_read_data(8'h55);
      read_data(read_val);
      check_read_data(8'h66);
      read_data(read_val);
      check_read_data(8'h77);
      read_data(read_val);
      check_read_data(8'h88);
      read_data(read_val);
      check_read_data(8'h99);
      wait_pointer_sync();
      check_empty(1);
      
      // [REQ_INDEPENDENT_OPERATION] Test independent operations
      $display("Testing independent operations...");
      
      // Write only
      write_data(8'hAA);
      write_data(8'hBB);
      wait_pointer_sync();
      check_empty(0);
      
      // Read only
      read_data(read_val);
      wait_pointer_sync();
      check_read_data(8'hAA);
      
      // Both enabled
      @(negedge wr_clk);
      wr_en = 1;
      wr_data = 8'hCC;
      @(negedge rd_clk);
      rd_en = 1;
      @(negedge wr_clk);
      wr_en = 0;
      @(negedge rd_clk);
      rd_en = 0;
      wait_pointer_sync();
      
      // Both disabled
      @(negedge wr_clk);
      wr_en = 0;
      @(negedge rd_clk);
      rd_en = 0;
      wait_pointer_sync();
      
      // Read remaining
      read_data(read_val);
      check_read_data(8'hBB);
      read_data(read_val);
      check_read_data(8'hCC);
      wait_pointer_sync();
      check_empty(1);
      
      // [REQ_CLOCK_DOMAIN_SYNC] Test synchronization
      $display("Testing clock domain synchronization...");
      
      // Write data and check read side sees it
      write_data(8'hDE);
      write_data(8'hAD);
      wait_pointer_sync();
      
      // Read data
      read_data(read_val);
      check_read_data(8'hDE);
      read_data(read_val);
      check_read_data(8'hAD);
      wait_pointer_sync();
      check_empty(1);
      
      // Test with different clock frequencies
      $display("Testing with different clock frequencies...");
      write_data(8'h12);
      wait_pointer_sync();
      read_data(read_val);
      check_read_data(8'h12);
      
      // Final checks
      wait_pointer_sync();
      check_empty(1);
      check_full(0);
      
      $display("ALL TESTS PASSED");
      $finish;
   end
   
   // Watchdog timeout
   initial begin
      #1000000;
      $fatal(1, "FAIL: Testbench timeout");
   end
   
endmodule
