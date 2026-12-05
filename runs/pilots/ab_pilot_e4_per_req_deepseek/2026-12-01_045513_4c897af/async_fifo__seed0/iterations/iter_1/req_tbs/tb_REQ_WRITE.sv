`timescale 1ns/1ps

module tb_REQ_WRITE;
   // DUT parameters
   parameter W = 8;
   parameter DP = 4;
   parameter WR_FAST = 1;
   parameter RD_FAST = 1;
   parameter FULL_DP = DP;
   parameter EMPTY_DP = 0;
   parameter AW = 2;
   
   // Testbench signals
   reg wr_clk = 0;
   reg wr_reset_n = 0;
   reg wr_en = 0;
   reg [W-1:0] wr_data = 0;
   wire full;
   wire afull;
   reg rd_clk = 0;
   reg rd_reset_n = 0;
   reg rd_en = 0;
   wire empty;
   wire aempty;
   wire [W-1:0] rd_data;
   
   // Expected state
   reg [W-1:0] expected_mem [0:DP-1];
   reg [AW:0] expected_wr_ptr = 0;
   reg [AW:0] expected_rd_ptr = 0;
   integer i;
   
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
   
   // Task to reset the FIFO
   task reset_fifo;
      begin
         wr_reset_n = 0;
         rd_reset_n = 0;
         wr_en = 0;
         rd_en = 0;
         repeat (2) @(posedge wr_clk);
         repeat (2) @(posedge rd_clk);
         wr_reset_n = 1;
         rd_reset_n = 1;
         repeat (2) @(posedge wr_clk);
         repeat (2) @(posedge rd_clk);
         // Initialize expected state
         expected_wr_ptr = 0;
         expected_rd_ptr = 0;
         for (i = 0; i < DP; i = i + 1) begin
            expected_mem[i] = 0;
         end
      end
   endtask
   
   // Task to perform a write operation
   task do_write;
      input [W-1:0] data;
      input expect_success;
      begin
         // Check full before attempting write
         @(negedge wr_clk);
         if (expect_success) begin
            if (full) begin
               $fatal(1, "FAIL: [REQ_WRITE] Write attempted when full");
            end
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            // Check write pointer advanced
            if (expected_wr_ptr + 1 != dut.wr_ptr) begin
               $fatal(1, "FAIL: [REQ_WRITE] Write pointer did not advance after write");
            end
            // Check data stored in memory
            if (dut.mem[expected_wr_ptr[AW-1:0]] !== data) begin
               $fatal(1, "FAIL: [REQ_WRITE] Data not stored correctly at address %0d", expected_wr_ptr[AW-1:0]);
            end
            expected_mem[expected_wr_ptr[AW-1:0]] = data;
            expected_wr_ptr = expected_wr_ptr + 1;
         end else begin
            // For disabled write, check full condition
            if (!full) begin
               $fatal(1, "FAIL: [REQ_WRITE] Write succeeded when expected to fail");
            end
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            // Check write pointer did not advance
            if (expected_wr_ptr != dut.wr_ptr) begin
               $fatal(1, "FAIL: [REQ_WRITE] Write pointer advanced when write should be disabled");
            end
            // Check memory unchanged
            if (dut.mem[expected_wr_ptr[AW-1:0]] !== expected_mem[expected_wr_ptr[AW-1:0]]) begin
               $fatal(1, "FAIL: [REQ_WRITE] Memory changed when write should be disabled");
            end
         end
         wr_en = 0;
         wr_data = 0;
      end
   endtask
   
   // Task to perform a read operation (to free space)
   task do_read;
      begin
         @(negedge rd_clk);
         if (empty) begin
            $fatal(1, "FAIL: [REQ_WRITE] Read attempted when empty");
         end
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         expected_rd_ptr = expected_rd_ptr + 1;
         rd_en = 0;
      end
   endtask
   
   // Task to verify read data
   task check_read_data;
      input [W-1:0] expected_data;
      input [31:0] position;
      begin
         @(negedge rd_clk);
         if (empty) begin
            $fatal(1, "FAIL: [REQ_WRITE] Read attempted when empty at position %0d", position);
         end
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         if (rd_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE] Read data mismatch at position %0d: expected %h, got %h", 
                   position, expected_data, rd_data);
         end
         rd_en = 0;
         expected_rd_ptr = expected_rd_ptr + 1;
      end
   endtask
   
   // Test sequence
   initial begin
      // Reset the FIFO
      reset_fifo();
      
      // Verify reset state
      if (!empty) begin
         $fatal(1, "FAIL: [REQ_WRITE] FIFO not empty after reset");
      end
      if (full) begin
         $fatal(1, "FAIL: [REQ_WRITE] FIFO full after reset");
      end
      
      // Test 1: write_zero - Write zero data
      $display("Test: write_zero");
      do_write(8'h00, 1);
      
      // Test 2: write_nonzero - Write non-zero data
      $display("Test: write_nonzero");
      do_write(8'hA5, 1);
      do_write(8'h5A, 1);
      
      // Test 3: write_disabled - Write when full
      $display("Test: write_disabled");
      // FIFO should be full now (3 entries written, 1 more to fill)
      do_write(8'hFF, 1); // This should succeed (4th entry)
      
      // Now FIFO should be full
      if (!full) begin
         $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after 4 writes");
      end
      do_write(8'h11, 0); // This write should be disabled
      
      // Read one entry to make space
      do_read();
      
      // Test 4: write_last_address - Write to last address
      $display("Test: write_last_address");
      // Write to address 3 (last address)
      do_write(8'h22, 1);
      
      // Verify all data in order
      check_read_data(8'h00, 0);
      check_read_data(8'hA5, 1);
      check_read_data(8'h5A, 2);
      check_read_data(8'hFF, 3);
      check_read_data(8'h22, 4);
      
      // Additional check: write pointer wraps correctly
      $display("Test: write pointer wrap");
      // Read remaining entries to empty the FIFO
      while (!empty) begin
         do_read();
      end
      
      // Write to last address and wrap
      do_write(8'h33, 1); // This writes to address 0 (wrapped)
      do_write(8'h44, 1); // This writes to address 1
      do_write(8'h55, 1); // This writes to address 2
      do_write(8'h66, 1); // This writes to address 3
      
      // Verify wrapped writes
      check_read_data(8'h33, 0);
      check_read_data(8'h44, 1);
      check_read_data(8'h55, 2);
      check_read_data(8'h66, 3);
      
      // Test disabled write when not full (write_en low)
      $display("Test: write_disabled_not_full");
      @(negedge wr_clk);
      wr_en = 0;
      wr_data = 8'h77;
      @(posedge wr_clk);
      #1;
      if (expected_wr_ptr != dut.wr_ptr) begin
         $fatal(1, "FAIL: [REQ_WRITE] Write pointer advanced when wr_en low");
      end
      wr_data = 0;
      
      $display("PASS: [REQ_WRITE]");
      $finish;
   end
   
endmodule
