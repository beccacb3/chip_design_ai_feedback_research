module tb_REQ_READ;
   // Parameters matching DUT defaults
   parameter W = 8;
   parameter DP = 4;
   parameter WR_FAST = 1;
   parameter RD_FAST = 1;
   parameter FULL_DP = DP;
   parameter EMPTY_DP = 0;
   parameter AW = 2;
   
   // Testbench signals
   reg wr_clk, wr_reset_n, wr_en;
   reg [W-1:0] wr_data;
   reg rd_clk, rd_reset_n, rd_en;
   wire [W-1:0] rd_data;
   wire full, empty, afull, aempty;
   
   // Clock generation
   initial begin
      wr_clk = 0;
      rd_clk = 0;
      forever #5 wr_clk = ~wr_clk;
   end
   
   initial begin
      forever #7 rd_clk = ~rd_clk;
   end
   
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
   
   // Test control
   integer errors;
   reg [W-1:0] expected_data;
   reg [AW:0] expected_count;
   reg [W-1:0] mem_model [0:DP-1];
   integer i;
   integer timeout_count;
   
   // Task to reset FIFO
   task reset_fifo;
      begin
         wr_reset_n = 0;
         rd_reset_n = 0;
         wr_en = 0;
         rd_en = 0;
         wr_data = 0;
         repeat (2) @(posedge wr_clk);
         repeat (2) @(posedge rd_clk);
         wr_reset_n = 1;
         rd_reset_n = 1;
         repeat (2) @(posedge wr_clk);
         repeat (2) @(posedge rd_clk);
         expected_count = 0;
         errors = 0;
      end
   endtask
   
   // Task to wait until FIFO is not full
   task wait_not_full;
      begin
         timeout_count = 0;
         // Wait for full to deassert with timeout
         while (full && timeout_count < 100) begin
            @(negedge wr_clk);
            timeout_count = timeout_count + 1;
         end
         if (full) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO stuck full");
         end
      end
   endtask
   
   // Task to wait until FIFO is not empty
   task wait_not_empty;
      begin
         timeout_count = 0;
         // Wait for empty to deassert with timeout
         while (empty && timeout_count < 100) begin
            @(negedge rd_clk);
            timeout_count = timeout_count + 1;
         end
         if (empty) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO stuck empty");
         end
      end
   endtask
   
   // Task to write data
   task write_fifo;
      input [W-1:0] data;
      begin
         // Wait until FIFO is not full
         wait_not_full;
         
         // Drive write on negedge to avoid race
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = data;
         @(posedge wr_clk);
         #1;
         
         // Check write was accepted
         if (full) begin
            $fatal(1, "FAIL: [REQ_READ] Write attempted when full");
         end
         
         // Update model
         mem_model[expected_count[AW-1:0]] = data;
         expected_count = expected_count + 1;
         
         // Deassert write
         wr_en = 0;
         wr_data = 0;
         
         // Allow full/empty status to update
         repeat (2) @(negedge wr_clk);
      end
   endtask
   
   // Task to read data and check
   task read_fifo;
      input [W-1:0] expected;
      begin
         // Wait until FIFO is not empty
         wait_not_empty;
         
         // Drive read on negedge to avoid race
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         
         // Check read was valid
         if (empty) begin
            $fatal(1, "FAIL: [REQ_READ] Read attempted when empty");
         end
         
         // Check data
         if (rd_data !== expected) begin
            $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %0d, got %0d", expected, rd_data);
         end
         
         // Update model
         expected_count = expected_count - 1;
         
         // Deassert read
         rd_en = 0;
         
         // Allow full/empty status to update
         repeat (2) @(negedge rd_clk);
      end
   endtask
   
   // Task to check empty state
   task check_empty;
      begin
         timeout_count = 0;
         // Wait for empty to assert
         while (!empty && timeout_count < 100) begin
            @(negedge rd_clk);
            timeout_count = timeout_count + 1;
         end
         if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should be empty");
         end
      end
   endtask
   
   // Task to check non-empty state
   task check_not_empty;
      begin
         timeout_count = 0;
         // Wait for empty to deassert
         while (empty && timeout_count < 100) begin
            @(negedge rd_clk);
            timeout_count = timeout_count + 1;
         end
         if (empty) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should not be empty");
         end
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
      expected_count = 0;
      errors = 0;
      
      // Reset
      repeat (2) @(posedge wr_clk);
      repeat (2) @(posedge rd_clk);
      wr_reset_n = 1;
      rd_reset_n = 1;
      repeat (2) @(posedge wr_clk);
      repeat (2) @(posedge rd_clk);
      
      // Test 1: read_enabled - basic read after write
      $display("Test 1: read_enabled");
      write_fifo(8'hA5);
      write_fifo(8'h5A);
      write_fifo(8'hFF);
      write_fifo(8'h00);
      
      // Check FIFO is not empty
      check_not_empty;
      
      // Read all data in order
      read_fifo(8'hA5);
      read_fifo(8'h5A);
      read_fifo(8'hFF);
      read_fifo(8'h00);
      
      // Check FIFO is empty
      check_empty;
      
      // Test 2: read_disabled - no read when rd_en is low
      $display("Test 2: read_disabled");
      write_fifo(8'h11);
      write_fifo(8'h22);
      
      // Try to read with rd_en low
      @(negedge rd_clk);
      rd_en = 0;
      @(posedge rd_clk);
      #1;
      if (rd_data !== 8'h11) begin
         $fatal(1, "FAIL: [REQ_READ] Read data changed when rd_en was low");
      end
      expected_count = 2; // Should still have 2 items
      
      // Now read with rd_en high
      read_fifo(8'h11);
      read_fifo(8'h22);
      check_empty;
      
      // Test 3: read_zero - reading zero value
      $display("Test 3: read_zero");
      write_fifo(8'h00);
      write_fifo(8'h01);
      read_fifo(8'h00);
      read_fifo(8'h01);
      check_empty;
      
      // Test 4: read_nonzero - reading non-zero values
      $display("Test 4: read_nonzero");
      write_fifo(8'h7F);
      write_fifo(8'h80);
      write_fifo(8'hFF);
      read_fifo(8'h7F);
      read_fifo(8'h80);
      read_fifo(8'hFF);
      check_empty;
      
      // Test 5: read_last_address - reading from last memory location
      $display("Test 5: read_last_address");
      // Fill FIFO completely
      for (i = 0; i < DP; i = i + 1) begin
         write_fifo(i[W-1:0]);
      end
      
      // Read all data, including from last address
      for (i = 0; i < DP; i = i + 1) begin
         read_fifo(i[W-1:0]);
      end
      check_empty;
      
      // Test wrap-around behavior
      $display("Test 6: wrap-around");
      // Write and read multiple times to test pointer wrap
      for (i = 0; i < DP*2; i = i + 1) begin
         write_fifo(i[W-1:0]);
         read_fifo(i[W-1:0]);
      end
      check_empty;
      
      // Final check
      if (errors != 0) begin
         $fatal(1, "FAIL: [REQ_READ] Test completed with %0d errors", errors);
      end
      
      $display("PASS: [REQ_READ]");
      $finish;
   end
   
   // Timeout watchdog
   initial begin
      #10000;
      $fatal(1, "FAIL: [REQ_READ] Test timeout");
   end
   
endmodule
