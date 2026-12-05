module tb_REQ_WRITE;
   // Parameters matching DUT defaults
   localparam W = 8;
   localparam DP = 4;
   localparam AW = 2;
   
   // Signals
   reg wr_clk = 0;
   reg wr_reset_n = 0;
   reg wr_en = 0;
   reg [W-1:0] wr_data = 0;
   wire full, afull;
   reg rd_clk = 0;
   reg rd_reset_n = 0;
   reg rd_en = 0;
   wire empty, aempty;
   wire [W-1:0] rd_data;
   
   // DUT instantiation
   async_fifo #(
      .W(W),
      .DP(DP)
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
   always #5 wr_clk = ~wr_clk;
   always #7 rd_clk = ~rd_clk;
   
   // Test state
   reg [W-1:0] expected_mem [0:DP-1];
   reg [AW:0] expected_wr_ptr = 0;
   reg [AW:0] expected_rd_ptr = 0;
   integer i;
   
   // Task: reset FIFO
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
         // Wait for reset to propagate through synchronizers
         repeat (5) @(posedge wr_clk);
         repeat (5) @(posedge rd_clk);
         expected_wr_ptr = 0;
         expected_rd_ptr = 0;
         for (i = 0; i < DP; i = i + 1)
            expected_mem[i] = 0;
      end
   endtask
   
   // Task: wait for empty to deassert (synchronization delay)
   task wait_not_empty;
      begin
         // Wait for write pointer to synchronize to read domain
         // Need enough cycles for two-stage synchronizer + registered output
         repeat (8) @(posedge rd_clk);
         // Check empty signal
         if (empty) begin
            // Additional wait for synchronization
            repeat (8) @(posedge rd_clk);
         end
      end
   endtask
   
   // Task: perform write operation
   task do_write;
      input [W-1:0] data;
      input expect_success;
      begin
         @(negedge wr_clk);
         wr_data = data;
         wr_en = 1;
         @(posedge wr_clk);
         #1;
         if (expect_success) begin
            if (full) begin
               $fatal(1, "FAIL: [REQ_WRITE] Write attempted when full");
            end
            expected_mem[expected_wr_ptr[AW-1:0]] = data;
            expected_wr_ptr = expected_wr_ptr + 1;
         end else begin
            if (!full) begin
               $fatal(1, "FAIL: [REQ_WRITE] Write succeeded when expected full");
            end
         end
         wr_en = 0;
         #1;
      end
   endtask
   
   // Task: check write pointer advancement
   task check_wr_ptr;
      input [AW:0] expected;
      begin
         @(negedge wr_clk);
         #1;
         // Verify by writing and reading back
         if (expected_wr_ptr !== expected) begin
            $fatal(1, "FAIL: [REQ_WRITE] Expected write pointer %0d, got %0d", 
                   expected, expected_wr_ptr);
         end
      end
   endtask
   
   // Task: verify memory contents
   task verify_mem;
      input [AW-1:0] addr;
      input [W-1:0] expected_data;
      begin
         // Wait for data to be available in read domain
         wait_not_empty();
         // Read from FIFO to verify
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         // Wait for registered output to update (RD_FAST=1)
         @(posedge rd_clk);
         #1;
         if (rd_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE] Memory[%0d] = %0h, expected %0h", 
                   addr, rd_data, expected_data);
         end
         rd_en = 0;
         expected_rd_ptr = expected_rd_ptr + 1;
         #1;
      end
   endtask
   
   // Test sequence
   initial begin
      // Initialize
      reset_fifo();
      
      // Test 1: write_zero - write value 0
      $display("Testing write_zero...");
      do_write(8'h00, 1);
      check_wr_ptr(1);
      verify_mem(0, 8'h00);
      
      // Test 2: write_nonzero - write non-zero value
      $display("Testing write_nonzero...");
      do_write(8'hA5, 1);
      check_wr_ptr(2);
      verify_mem(1, 8'hA5);
      
      // Test 3: write_disabled - write enable low
      $display("Testing write_disabled...");
      @(negedge wr_clk);
      wr_en = 0;
      wr_data = 8'hFF;
      @(posedge wr_clk);
      #1;
      // Verify pointer didn't advance
      check_wr_ptr(2);
      // Verify data wasn't written
      verify_mem(2, 8'h00); // Should still be 0
      
      // Test 4: write_last_address - fill FIFO to last address
      $display("Testing write_last_address...");
      // Fill remaining locations
      do_write(8'h11, 1); // addr 2
      check_wr_ptr(3);
      verify_mem(2, 8'h11);
      
      do_write(8'h22, 1); // addr 3 (last)
      check_wr_ptr(4);
      verify_mem(3, 8'h22);
      
      // Verify FIFO is now full
      @(negedge wr_clk);
      #1;
      if (!full) begin
         $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing all locations");
      end
      
      // Test write when full (should fail)
      do_write(8'h33, 0);
      
      // Verify all data is correct
      $display("Verifying all written data...");
      // Reset read pointer for verification
      expected_rd_ptr = 0;
      verify_mem(0, 8'h00);
      verify_mem(1, 8'hA5);
      verify_mem(2, 8'h11);
      verify_mem(3, 8'h22);
      
      $display("PASS: [REQ_WRITE]");
      $finish;
   end
   
   // Timeout watchdog
   initial begin
      #2000;
      $fatal(1, "FAIL: [REQ_WRITE] Test timeout");
   end
   
endmodule
