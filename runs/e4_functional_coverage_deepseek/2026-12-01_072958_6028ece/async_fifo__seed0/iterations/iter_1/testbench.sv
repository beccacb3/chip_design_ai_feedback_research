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
   integer errors = 0;
   reg [W-1:0] expected_data [0:DP-1];
   integer write_count = 0;
   integer read_count = 0;
   integer i, j;
   
   // Clock generation
   initial begin
      wr_clk = 0;
      rd_clk = 0;
   end
   
   always #5 wr_clk = ~wr_clk;  // 100MHz
   always #7 rd_clk = ~rd_clk;  // ~71MHz
   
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
   
   // Task: Reset both domains with sufficient settling time
   task reset_all;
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
         // Allow synchronizers to settle - need more time for cross-domain sync
         repeat (50) @(posedge wr_clk);
         repeat (50) @(posedge rd_clk);
         #50;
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
         if (write_count < DP) begin
            expected_data[write_count] = data;
            write_count = write_count + 1;
         end
      end
   endtask
   
   // Task: Read data (with output)
   task read_data;
      output [W-1:0] data;
      begin
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         rd_en = 0;
         data = rd_data;
         if (read_count < DP) begin
            read_count = read_count + 1;
         end
      end
   endtask
   
   // Task: Read data (without output, for flag checks)
   task read_data_no_check;
      reg [W-1:0] dummy;
      begin
         read_data(dummy);
      end
   endtask
   
   // Test 1: [REQ_RESET] Reset behavior
   task test_reset;
      begin
         $display("Testing [REQ_RESET]...");
         reset_all();
         
         // Check reset values after synchronization has settled
         @(negedge wr_clk);
         #1;
         if (full !== 0) $fatal(1, "[REQ_RESET] FAIL: full not deasserted after reset");
         if (afull !== 0) $fatal(1, "[REQ_RESET] FAIL: afull not deasserted after reset");
         
         @(negedge rd_clk);
         #1;
         if (empty !== 1) $fatal(1, "[REQ_RESET] FAIL: empty not asserted after reset");
         // aempty may take additional cycles to propagate through synchronizers
         // Check after additional settling time
         repeat (10) @(posedge rd_clk);
         #1;
         if (aempty !== 1) $fatal(1, "[REQ_RESET] FAIL: aempty not asserted after reset");
         
         // Test write reset only
         wr_reset_n = 0;
         repeat (4) @(posedge wr_clk);
         wr_reset_n = 1;
         repeat (50) @(posedge wr_clk);
         repeat (50) @(posedge rd_clk);
         
         // Test read reset only
         rd_reset_n = 0;
         repeat (4) @(posedge rd_clk);
         rd_reset_n = 1;
         repeat (50) @(posedge rd_clk);
         repeat (50) @(posedge wr_clk);
         
         // Verify flags after individual resets
         @(negedge wr_clk);
         #1;
         if (full !== 0) $fatal(1, "[REQ_RESET] FAIL: full not deasserted after write reset");
         if (afull !== 0) $fatal(1, "[REQ_RESET] FAIL: afull not deasserted after write reset");
         
         @(negedge rd_clk);
         #1;
         if (empty !== 1) $fatal(1, "[REQ_RESET] FAIL: empty not asserted after read reset");
         repeat (10) @(posedge rd_clk);
         #1;
         if (aempty !== 1) $fatal(1, "[REQ_RESET] FAIL: aempty not asserted after read reset");
         
         $display("[REQ_RESET] PASSED");
      end
   endtask
   
   // Test 2: [REQ_WRITE] Write operations
   task test_write;
      begin
         $display("Testing [REQ_WRITE]...");
         reset_all();
         
         // Write zero
         write_data(8'h00);
         #20;
         if (empty !== 0) $fatal(1, "[REQ_WRITE] FAIL: empty not deasserted after write");
         
         // Write nonzero
         write_data(8'hA5);
         #20;
         
         // Write disabled
         @(negedge wr_clk);
         wr_en = 0;
         wr_data = 8'hFF;
         @(posedge wr_clk);
         #1;
         if (write_count != 2) $fatal(1, "[REQ_WRITE] FAIL: write_count changed when disabled");
         
         // Write last address
         write_data(8'h5A);
         write_data(8'h3C);
         #20;
         if (full !== 1) $fatal(1, "[REQ_WRITE] FAIL: full not asserted when FIFO full");
         
         $display("[REQ_WRITE] PASSED");
      end
   endtask
   
   // Test 3: [REQ_READ] Read operations
   task test_read;
      reg [W-1:0] read_val;
      begin
         $display("Testing [REQ_READ]...");
         reset_all();
         
         // Fill FIFO with known data
         write_data(8'h11);
         write_data(8'h22);
         write_data(8'h33);
         write_data(8'h44);
         #20;
         
         // Read enabled
         read_data(read_val);
         if (read_val !== 8'h11) $fatal(1, "[REQ_READ] FAIL: first read data mismatch");
         
         // Read disabled
         @(negedge rd_clk);
         rd_en = 0;
         @(posedge rd_clk);
         #1;
         if (read_count != 1) $fatal(1, "[REQ_READ] FAIL: read_count changed when disabled");
         
         // Read zero and nonzero
         read_data(read_val);
         if (read_val !== 8'h22) $fatal(1, "[REQ_READ] FAIL: second read data mismatch");
         read_data(read_val);
         if (read_val !== 8'h33) $fatal(1, "[REQ_READ] FAIL: third read data mismatch");
         
         // Read last address
         read_data(read_val);
         if (read_val !== 8'h44) $fatal(1, "[REQ_READ] FAIL: fourth read data mismatch");
         #20;
         if (empty !== 1) $fatal(1, "[REQ_READ] FAIL: empty not asserted after reading all");
         
         $display("[REQ_READ] PASSED");
      end
   endtask
   
   // Test 4: [REQ_FULL_FLAGS] Full and almost full flags
   task test_full_flags;
      begin
         $display("Testing [REQ_FULL_FLAGS]...");
         reset_all();
         
         // Check not almost full initially
         if (afull !== 0) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull asserted when empty");
         
         // Fill to almost full (3 entries for DP=4)
         write_data(8'h01);
         write_data(8'h02);
         write_data(8'h03);
         #20;
         if (afull !== 1) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull not asserted at 3 entries");
         if (full !== 0) $fatal(1, "[REQ_FULL_FLAGS] FAIL: full asserted at 3 entries");
         
         // Fill to full
         write_data(8'h04);
         #20;
         if (full !== 1) $fatal(1, "[REQ_FULL_FLAGS] FAIL: full not asserted at 4 entries");
         if (afull !== 1) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull not asserted at 4 entries");
         
         // Read one to deassert full
         read_data_no_check();
         #20;
         if (full !== 0) $fatal(1, "[REQ_FULL_FLAGS] FAIL: full not deasserted after read");
         if (afull !== 1) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull not asserted at 3 entries");
         
         $display("[REQ_FULL_FLAGS] PASSED");
      end
   endtask
   
   // Test 5: [REQ_EMPTY_FLAGS] Empty and almost empty flags
   task test_empty_flags;
      begin
         $display("Testing [REQ_EMPTY_FLAGS]...");
         reset_all();
         
         // Check empty and almost empty initially
         if (empty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: empty not asserted initially");
         // aempty may need settling time
         repeat (10) @(posedge rd_clk);
         #1;
         if (aempty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty not asserted initially");
         
         // Write one entry
         write_data(8'h01);
         #20;
         if (empty !== 0) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: empty not deasserted after write");
         if (aempty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty not asserted with 1 entry");
         
         // Write second entry
         write_data(8'h02);
         #20;
         if (aempty !== 0) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty not deasserted with 2 entries");
         
         // Read back to empty
         read_data_no_check();
         read_data_no_check();
         #20;
         if (empty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: empty not asserted after reading all");
         repeat (10) @(posedge rd_clk);
         #1;
         if (aempty !== 1) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty not asserted when empty");
         
         $display("[REQ_EMPTY_FLAGS] PASSED");
      end
   endtask
   
   // Test 6: [REQ_CLOCK_DOMAIN_SYNC] Clock domain synchronization
   task test_clock_sync;
      reg [W-1:0] read_val;
      begin
         $display("Testing [REQ_CLOCK_DOMAIN_SYNC]...");
         reset_all();
         
         // Write data and read with different clock frequencies
         write_data(8'hDE);
         write_data(8'hAD);
         write_data(8'hBE);
         write_data(8'hEF);
         #50;
         
         // Read all data
         read_data(read_val);
         if (read_val !== 8'hDE) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: sync read 1 mismatch");
         read_data(read_val);
         if (read_val !== 8'hAD) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: sync read 2 mismatch");
         read_data(read_val);
         if (read_val !== 8'hBE) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: sync read 3 mismatch");
         read_data(read_val);
         if (read_val !== 8'hEF) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: sync read 4 mismatch");
         
         $display("[REQ_CLOCK_DOMAIN_SYNC] PASSED");
      end
   endtask
   
   // Test 7: [REQ_POINTER_WRAPAROUND] Pointer wraparound
   task test_pointer_wraparound;
      reg [W-1:0] read_val;
      integer k;
      begin
         $display("Testing [REQ_POINTER_WRAPAROUND]...");
         reset_all();
         
         // Write and read multiple times to cause wraparound
         for (k = 0; k < 3; k = k + 1) begin
            write_data(k*16 + 8'h01);
            write_data(k*16 + 8'h02);
            write_data(k*16 + 8'h03);
            write_data(k*16 + 8'h04);
            #20;
            
            read_data(read_val);
            if (read_val !== k*16 + 8'h01) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: wrap read 1 mismatch");
            read_data(read_val);
            if (read_val !== k*16 + 8'h02) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: wrap read 2 mismatch");
            read_data(read_val);
            if (read_val !== k*16 + 8'h03) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: wrap read 3 mismatch");
            read_data(read_val);
            if (read_val !== k*16 + 8'h04) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: wrap read 4 mismatch");
            #20;
         end
         
         $display("[REQ_POINTER_WRAPAROUND] PASSED");
      end
   endtask
   
   // Test 8: [REQ_INDEPENDENT_OPERATION] Independent operations
   task test_independent;
      reg [W-1:0] read_val;
      begin
         $display("Testing [REQ_INDEPENDENT_OPERATION]...");
         reset_all();
         
         // Write only
         write_data(8'h10);
         write_data(8'h20);
         #20;
         if (write_count != 2) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: write_count incorrect");
         
         // Read only
         read_data(read_val);
         if (read_val !== 8'h10) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: read only mismatch");
         
         // Both enabled
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = 8'h30;
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge wr_clk);
         @(posedge rd_clk);
         #1;
         wr_en = 0;
         rd_en = 0;
         read_val = rd_data;
         if (read_val !== 8'h20) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: both enabled read mismatch");
         
         // Both disabled
         @(negedge wr_clk);
         wr_en = 0;
         @(negedge rd_clk);
         rd_en = 0;
         @(posedge wr_clk);
         @(posedge rd_clk);
         #1;
         if (write_count != 3) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: write_count changed when disabled");
         if (read_count != 2) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: read_count changed when disabled");
         
         $display("[REQ_INDEPENDENT_OPERATION] PASSED");
      end
   endtask
   
   // Main test sequence
   initial begin
      // Initialize signals
      wr_reset_n = 0;
      rd_reset_n = 0;
      wr_en = 0;
      rd_en = 0;
      wr_data = 0;
      
      // Run all tests
      test_reset();
      test_write();
      test_read();
      test_full_flags();
      test_empty_flags();
      test_clock_sync();
      test_pointer_wraparound();
      test_independent();
      
      // All tests passed
      $display("ALL TESTS PASSED");
      $finish;
   end
   
   // Timeout watchdog
   initial begin
      #100000;
      $display("TIMEOUT: Testbench exceeded time limit");
      $fatal(1, "TIMEOUT: Testbench did not complete");
   end
   
endmodule
