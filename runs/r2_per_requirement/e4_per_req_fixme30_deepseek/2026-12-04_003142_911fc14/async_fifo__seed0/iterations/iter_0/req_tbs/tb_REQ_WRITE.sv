module tb_REQ_WRITE;
   // Parameters matching DUT defaults
   localparam W = 8;
   localparam DP = 4;
   localparam AW = 2;
   
   // DUT signals
   logic wr_clk = 0;
   logic wr_reset_n = 0;
   logic wr_en;
   logic [W-1:0] wr_data;
   logic full, afull;
   logic rd_clk = 0;
   logic rd_reset_n = 0;
   logic rd_en = 0;
   logic empty, aempty;
   logic [W-1:0] rd_data;
   
   // Test variables
   logic [W-1:0] expected_data [0:DP-1];
   int write_count;
   logic [AW:0] expected_wr_ptr;
   
   // Clock generation
   always #5 wr_clk = ~wr_clk;
   always #7 rd_clk = ~rd_clk;
   
   // DUT instantiation
   async_fifo #(
      .W(W),
      .DP(DP),
      .WR_FAST(1'b1),
      .RD_FAST(1'b1),
      .FULL_DP(DP),
      .EMPTY_DP(0)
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
   
   // Task to perform reset
   task do_reset();
      begin
         wr_reset_n = 0;
         rd_reset_n = 0;
         wr_en = 0;
         rd_en = 0;
         wr_data = 0;
         write_count = 0;
         expected_wr_ptr = 0;
         repeat (5) @(posedge wr_clk);
         @(negedge wr_clk);
         wr_reset_n = 1;
         rd_reset_n = 1;
         repeat (5) @(posedge wr_clk);
         @(negedge wr_clk);
      end
   endtask
   
   // Task to perform a write operation
   task do_write(input logic [W-1:0] data, input logic enable);
      begin
         @(negedge wr_clk);
         wr_en = enable;
         wr_data = data;
         @(posedge wr_clk);
         @(negedge wr_clk);
         wr_en = 0;
         wr_data = 0;
      end
   endtask
   
   // Task to check write behavior
   task check_write(input logic [W-1:0] data, input logic enable, input int expected_count);
      begin
         if (enable && !full) begin
            // Check that write occurred
            if (write_count != expected_count) begin
               $fatal(1, "FAIL: [REQ_WRITE] Write count mismatch after write enable. Expected %0d, got %0d", expected_count, write_count);
            end
            // Verify data was stored by reading it back
            rd_en = 1;
            @(negedge rd_clk);
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;
            if (rd_data !== data) begin
               $fatal(1, "FAIL: [REQ_WRITE] Data mismatch after write. Expected %0h, got %0h", data, rd_data);
            end
         end
      end
   endtask
   
   // Test sequence
   initial begin
      // Reset
      do_reset();
      
      // Test 1: write_zero - Write zero data
      $display("Testing write_zero...");
      do_write(8'h00, 1);
      write_count++;
      check_write(8'h00, 1, write_count-1);
      
      // Test 2: write_nonzero - Write non-zero data
      $display("Testing write_nonzero...");
      do_write(8'hA5, 1);
      write_count++;
      check_write(8'hA5, 1, write_count-1);
      
      // Test 3: write_disabled - Disabled write should not change pointer
      $display("Testing write_disabled...");
      do_write(8'hFF, 0);
      // Verify pointer didn't advance by checking next write goes to same location
      do_write(8'h5A, 1);
      write_count++;
      check_write(8'h5A, 1, write_count-1);
      
      // Test 4: write_last_address - Write to last address
      $display("Testing write_last_address...");
      // Fill remaining locations
      while (write_count < DP) begin
         do_write(8'hC3, 1);
         write_count++;
      end
      // Verify last write was successful
      check_write(8'hC3, 1, write_count-1);
      
      // Verify full condition after filling
      if (!full) begin
         $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing %0d entries", DP);
      end
      
      // Test write when full - should not write
      $display("Testing write when full...");
      do_write(8'h11, 1);
      if (write_count != DP) begin
         $fatal(1, "FAIL: [REQ_WRITE] Write when full should not increment count");
      end
      
      // Read back all data to verify integrity
      $display("Verifying all written data...");
      for (int i = 0; i < DP; i++) begin
         rd_en = 1;
         @(negedge rd_clk);
         @(posedge rd_clk);
         @(negedge rd_clk);
         rd_en = 0;
         // Expected data for each write
         logic [W-1:0] expected;
         case (i)
            0: expected = 8'h00;
            1: expected = 8'hA5;
            2: expected = 8'h5A;
            default: expected = 8'hC3;
         endcase
         if (rd_data !== expected) begin
            $fatal(1, "FAIL: [REQ_WRITE] Read data mismatch at position %0d. Expected %0h, got %0h", i, expected, rd_data);
         end
      end
      
      $display("PASS: [REQ_WRITE]");
      $finish;
   end
   
   // Monitor for unexpected full during writes
   always @(posedge wr_clk) begin
      if (wr_en && full) begin
         $fatal(1, "FAIL: [REQ_WRITE] Write attempted when FIFO is full");
      end
   end
   
endmodule
