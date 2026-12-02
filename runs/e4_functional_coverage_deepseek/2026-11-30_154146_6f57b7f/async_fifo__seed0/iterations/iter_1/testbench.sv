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
   reg [W-1:0] read_value;
   
   // Task: Reset write domain
   task reset_write;
      begin
         wr_reset_n = 0;
         repeat (2) @(posedge wr_clk);
         wr_reset_n = 1;
         @(posedge wr_clk);
      end
   endtask
   
   // Task: Reset read domain
   task reset_read;
      begin
         rd_reset_n = 0;
         repeat (2) @(posedge rd_clk);
         rd_reset_n = 1;
         @(posedge rd_clk);
      end
   endtask
   
   // Task: Write data
   task write_data(input [W-1:0] data);
      begin
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = data;
         @(posedge wr_clk);
         #1;
         wr_en = 0;
         if (full) begin
            $fatal(1, "FAIL: [REQ_WRITE] Write attempted when full");
         end
      end
   endtask
   
   // Task: Read data
   task read_fifo_data(output [W-1:0] data);
      begin
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         rd_en = 0;
         if (empty) begin
            $fatal(1, "FAIL: [REQ_READ] Read attempted when empty");
         end
         data = rd_data;
      end
   endtask
   
   // Task: Check reset behavior
   task check_reset;
      begin
         // [REQ_RESET] Check reset initializes flags
         wr_reset_n = 0;
         rd_reset_n = 0;
         repeat (2) @(posedge wr_clk);
         repeat (2) @(posedge rd_clk);
         #1;
         if (!empty) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after reset");
         if (full) $fatal(1, "FAIL: [REQ_RESET] FIFO full after reset");
         if (aempty) $fatal(1, "FAIL: [REQ_RESET] FIFO not almost empty after reset");
         if (afull) $fatal(1, "FAIL: [REQ_RESET] FIFO almost full after reset");
         
         // Test write reset only
         wr_reset_n = 1;
         rd_reset_n = 0;
         repeat (2) @(posedge rd_clk);
         #1;
         if (!empty) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after read reset");
         
         // Test read reset only
         wr_reset_n = 0;
         rd_reset_n = 1;
         repeat (2) @(posedge wr_clk);
         #1;
         if (!empty) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after write reset");
         
         // Both released
         wr_reset_n = 1;
         rd_reset_n = 1;
         repeat (2) @(posedge wr_clk);
         repeat (2) @(posedge rd_clk);
         #1;
         if (!empty) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after both resets released");
      end
   endtask
   
   // Task: Test write operations
   task test_write;
      begin
         // [REQ_WRITE] Write zero
         write_data(8'h00);
         expected_data[0] = 8'h00;
         wr_count = 1;
         
         // [REQ_WRITE] Write nonzero
         write_data(8'hA5);
         expected_data[1] = 8'hA5;
         wr_count = 2;
         
         // [REQ_WRITE] Write disabled
         @(negedge wr_clk);
         wr_en = 0;
         wr_data = 8'hFF;
         @(posedge wr_clk);
         #1;
         // Verify no write occurred by checking occupancy
         if (full) $fatal(1, "FAIL: [REQ_WRITE] FIFO full after disabled write");
         
         // [REQ_WRITE] Write to last address
         write_data(8'h5A);
         expected_data[2] = 8'h5A;
         wr_count = 3;
         write_data(8'hC3);
         expected_data[3] = 8'hC3;
         wr_count = 4;
         
         // Check full
         if (!full) $fatal(1, "FAIL: [REQ_WRITE] FIFO not full after writing to last address");
      end
   endtask
   
   // Task: Test read operations
   task test_read;
      begin
         // [REQ_READ] Read enabled
         read_fifo_data(read_value);
         if (read_value !== expected_data[0]) 
            $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %h, got %h", expected_data[0], read_value);
         rd_count = 1;
         
         // [REQ_READ] Read disabled
         @(negedge rd_clk);
         rd_en = 0;
         @(posedge rd_clk);
         #1;
         // Verify no read occurred
         if (empty) $fatal(1, "FAIL: [REQ_READ] FIFO empty after disabled read");
         
         // [REQ_READ] Read zero and nonzero
         read_fifo_data(read_value);
         if (read_value !== expected_data[1]) 
            $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %h, got %h", expected_data[1], read_value);
         rd_count = 2;
         
         read_fifo_data(read_value);
         if (read_value !== expected_data[2]) 
            $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %h, got %h", expected_data[2], read_value);
         rd_count = 3;
         
         // [REQ_READ] Read last address
         read_fifo_data(read_value);
         if (read_value !== expected_data[3]) 
            $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %h, got %h", expected_data[3], read_value);
         rd_count = 4;
         
         // Check empty
         if (!empty) $fatal(1, "FAIL: [REQ_READ] FIFO not empty after reading last address");
      end
   endtask
   
   // Task: Test full flags
   task test_full_flags;
      begin
         // [REQ_FULL_FLAGS] Fill FIFO and check full
         for (i = 0; i < DP; i = i + 1) begin
            write_data(i[W-1:0]);
            expected_data[i] = i[W-1:0];
         end
         #1;
         if (!full) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO not full when full");
         if (!afull) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO not almost full when full");
         
         // [REQ_FULL_FLAGS] Read one and check full deasserted
         read_fifo_data(read_value);
         #1;
         if (full) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO still full after read");
         if (!afull) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO not almost full after one read");
         
         // [REQ_FULL_FLAGS] Read more to deassert almost full
         read_fifo_data(read_value);
         read_fifo_data(read_value);
         #1;
         if (afull) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO still almost full after multiple reads");
      end
   endtask
   
   // Task: Test empty flags
   task test_empty_flags;
      begin
         // [REQ_EMPTY_FLAGS] Check empty after reset
         #1;
         if (!empty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO not empty initially");
         if (!aempty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO not almost empty initially");
         
         // [REQ_EMPTY_FLAGS] Write one and check empty deasserted
         write_data(8'h11);
         #1;
         if (empty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO empty after write");
         if (aempty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO almost empty after write");
         
         // [REQ_EMPTY_FLAGS] Read it back and check empty asserted
         read_fifo_data(read_value);
         #1;
         if (!empty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO not empty after read");
         if (!aempty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO not almost empty after read");
      end
   endtask
   
   // Task: Test clock domain synchronization
   task test_clock_sync;
      begin
         // [REQ_CLOCK_DOMAIN_SYNC] Write data and read after sync
         write_data(8'hDE);
         write_data(8'hAD);
         write_data(8'hBE);
         write_data(8'hEF);
         
         // Wait for synchronization
         repeat (4) @(posedge rd_clk);
         #1;
         
         // Read all data
         read_fifo_data(read_value);
         if (read_value !== 8'hDE) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Sync read mismatch 1");
         read_fifo_data(read_value);
         if (read_value !== 8'hAD) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Sync read mismatch 2");
         read_fifo_data(read_value);
         if (read_value !== 8'hBE) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Sync read mismatch 3");
         read_fifo_data(read_value);
         if (read_value !== 8'hEF) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Sync read mismatch 4");
         
         // Test read pointer sync
         write_data(8'h01);
         write_data(8'h02);
         write_data(8'h03);
         write_data(8'h04);
         
         // Read all
         repeat (4) @(posedge rd_clk);
         read_fifo_data(read_value);
         read_fifo_data(read_value);
         read_fifo_data(read_value);
         read_fifo_data(read_value);
         
         // Write more and verify
         write_data(8'h10);
         write_data(8'h20);
         repeat (4) @(posedge rd_clk);
         read_fifo_data(read_value);
         if (read_value !== 8'h10) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write pointer sync mismatch");
         read_fifo_data(read_value);
         if (read_value !== 8'h20) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write pointer sync mismatch 2");
      end
   endtask
   
   // Task: Test pointer wraparound
   task test_wraparound;
      begin
         // [REQ_POINTER_WRAPAROUND] Fill and empty multiple times
         for (j = 0; j < 3; j = j + 1) begin
            // Fill
            for (i = 0; i < DP; i = i + 1) begin
               write_data((i + j*DP)[W-1:0]);
               expected_data[i] = (i + j*DP)[W-1:0];
            end
            #1;
            if (!full) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO not full after fill %0d", j);
            
            // Empty
            for (i = 0; i < DP; i = i + 1) begin
               read_fifo_data(read_value);
               if (read_value !== expected_data[i]) 
                  $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at wrap %0d, index %0d", j, i);
            end
            #1;
            if (!empty) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO not empty after drain %0d", j);
         end
      end
   endtask
   
   // Task: Test independent operation
   task test_independent;
      begin
         // [REQ_INDEPENDENT_OPERATION] Write only
         for (i = 0; i < DP; i = i + 1) begin
            write_data(i[W-1:0]);
            expected_data[i] = i[W-1:0];
         end
         #1;
         if (!full) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not full after write only");
         
         // [REQ_INDEPENDENT_OPERATION] Read only
         for (i = 0; i < DP; i = i + 1) begin
            read_fifo_data(read_value);
            if (read_value !== expected_data[i]) 
               $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read only mismatch at %0d", i);
         end
         #1;
         if (!empty) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not empty after read only");
         
         // [REQ_INDEPENDENT_OPERATION] Both enabled
         fork
            begin
               for (i = 0; i < 4; i = i + 1) begin
                  write_data((8'h30 + i)[W-1:0]);
               end
            end
            begin
               repeat (4) @(posedge rd_clk);
               for (i = 0; i < 4; i = i + 1) begin
                  read_fifo_data(read_value);
               end
            end
         join
         
         // [REQ_INDEPENDENT_OPERATION] Both disabled
         @(negedge wr_clk);
         wr_en = 0;
         @(negedge rd_clk);
         rd_en = 0;
         repeat (2) @(posedge wr_clk);
         repeat (2) @(posedge rd_clk);
         #1;
         // No operations should have occurred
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
      wr_count = 0;
      rd_count = 0;
      
      // Run tests
      check_reset;
      test_write;
      test_read;
      test_full_flags;
      test_empty_flags;
      test_clock_sync;
      test_wraparound;
      test_independent;
      
      // All tests passed
      $display("ALL TESTS PASSED");
      $finish;
   end
   
   // Timeout
   initial begin
      #100000;
      $fatal(1, "FAIL: Simulation timeout");
   end
   
endmodule
