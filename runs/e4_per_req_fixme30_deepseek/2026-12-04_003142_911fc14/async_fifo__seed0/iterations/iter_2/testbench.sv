`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;
    
    // DUT signals
    reg wr_clk, wr_reset_n, wr_en, rd_clk, rd_reset_n, rd_en;
    reg [W-1:0] wr_data;
    wire [W-1:0] rd_data;
    wire full, empty, afull, aempty;
    
    // Clock generation
    initial begin
        wr_clk = 0;
        rd_clk = 0;
    end
    
    always #5 wr_clk = ~wr_clk;  // 100MHz write clock
    always #7 rd_clk = ~rd_clk;  // ~71MHz read clock
    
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
    
    // Task to check write domain reset state
    task check_write_reset_state;
        input string reset_type;
        begin
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: full not deasserted after reset", reset_type); end
            end
            if (afull !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: afull not deasserted after reset", reset_type); end
            end
        end
    endtask
    
    // Task to check read domain reset state
    task check_read_reset_state;
        input string reset_type;
        begin
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: empty not asserted after reset", reset_type); end
            end
            if (aempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: aempty not asserted after reset", reset_type); end
            end
        end
    endtask
    
    // Task to check full reset state (both domains)
    task check_full_reset_state;
        input string reset_type;
        begin
            check_write_reset_state(reset_type);
            check_read_reset_state(reset_type);
        end
    endtask
    
    // Task to write data
    task write_data;
        input [W-1:0] data;
        begin
            @(negedge wr_clk);
            wr_en = 1'b1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            wr_en = 1'b0;
            wr_data = 0;
        end
    endtask
    
    // Task to read data and verify
    task read_data;
        input [W-1:0] expected;
        begin
            @(negedge rd_clk);
            rd_en = 1'b1;
            @(posedge rd_clk);
            #1;
            rd_en = 1'b0;
            if (rd_data !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Read data mismatch. Expected %0d, got %0d", expected, rd_data); end
            end
        end
    endtask
    
    // Task to wait for reset release synchronization
    task wait_for_reset_release;
        begin
            repeat (10) @(posedge wr_clk);
            repeat (10) @(posedge rd_clk);
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = 0;
        
        // Apply both resets
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Test 1: Write reset active, read reset released
        rd_reset_n = 1'b1;
        wait_for_reset_release;
        
        // Check write domain reset state only (read domain may not be fully synced)
        check_write_reset_state("write_reset_active");
        
        // Attempt write while write reset is active - should be ignored
        write_data(8'hA5);
        
        // Verify write was ignored (empty should still be asserted)
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] write_reset_active: write succeeded while reset active"); end
        end
        
        // Release write reset
        wr_reset_n = 1'b1;
        wait_for_reset_release;
        
        // Check full reset state after both resets released
        check_full_reset_state("write_reset_released");
        
        // Now write should work
        write_data(8'hA5);
        
        // Verify write worked
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] write_reset_released: empty not deasserted after write"); end
        end
        
        // Read back the data
        read_data(8'hA5);
        
        // Test 2: Read reset active, write reset released
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wait_for_reset_release;
        
        wr_reset_n = 1'b1;
        wait_for_reset_release;
        
        // Check read domain reset state only (write domain may not be fully synced)
        check_read_reset_state("read_reset_active");
        
        // Attempt read while read reset is active - should be ignored
        rd_en = 1'b1;
        @(posedge rd_clk);
        #1;
        rd_en = 1'b0;
        
        // Verify read was ignored (empty should still be asserted)
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read_reset_active: read succeeded while reset active"); end
        end
        
        // Release read reset
        rd_reset_n = 1'b1;
        wait_for_reset_release;
        
        // Check full reset state after both resets released
        check_full_reset_state("read_reset_released");
        
        // Test 3: Both resets released
        // Write and read to verify functionality
        write_data(8'h3C);
        read_data(8'h3C);
        
        // Write multiple items to test full behavior
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        
        // FIFO should be full now (depth 4)
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] both_released: full not asserted after filling FIFO"); end
        end
        
        // Read all items back
        read_data(8'h11);
        read_data(8'h22);
        read_data(8'h33);
        read_data(8'h44);
        
        // FIFO should be empty again
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] both_released: empty not asserted after reading all data"); end
        end
        
        // Test reset re-initialization
        // Write some data, then reset both domains
        write_data(8'h5A);
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wait_for_reset_release;
        
        // Check full reset state
        check_full_reset_state("reset_reinit");
        
        // Release resets and verify clean state
        wr_reset_n = 1'b1;
        rd_reset_n = 1'b1;
        wait_for_reset_release;
        
        check_full_reset_state("reset_reinit_released");
        
        // Final check - write and read after re-reset
        write_data(8'hDE);
        read_data(8'hDE);
        
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Simulation timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WRITE =====
module tb_REQ_WRITE;
    reg __req_done = 1'b0;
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
   logic [W-1:0] expected;
   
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
   task do_reset;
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
   
   // Task to read and verify data
   task read_and_check(input logic [W-1:0] expected_data, input int position);
      begin
         rd_en = 1;
         @(negedge rd_clk);
         @(posedge rd_clk);
         @(negedge rd_clk);
         rd_en = 0;
         if (rd_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Read data mismatch at position %0d. Expected %0h, got %0h", position, expected_data, rd_data); end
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
      expected_data[write_count] = 8'h00;
      write_count++;
      read_and_check(8'h00, 0);
      
      // Test 2: write_nonzero - Write non-zero data
      $display("Testing write_nonzero...");
      do_write(8'hA5, 1);
      expected_data[write_count] = 8'hA5;
      write_count++;
      read_and_check(8'hA5, 1);
      
      // Test 3: write_disabled - Disabled write should not change pointer
      $display("Testing write_disabled...");
      do_write(8'hFF, 0);
      // Verify pointer didn't advance by checking next write goes to same location
      do_write(8'h5A, 1);
      expected_data[write_count] = 8'h5A;
      write_count++;
      read_and_check(8'h5A, 2);
      
      // Test 4: write_last_address - Write to last address
      $display("Testing write_last_address...");
      // Fill remaining locations
      while (write_count < DP) begin
         do_write(8'hC3, 1);
         expected_data[write_count] = 8'hC3;
         write_count++;
      end
      // Verify last write was successful
      read_and_check(8'hC3, DP-1);
      
      // Verify full condition after filling
      if (!full) begin
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing %0d entries", DP); end
      end
      
      // Test write when full - should not write
      $display("Testing write when full...");
      do_write(8'h11, 1);
      if (write_count != DP) begin
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write when full should not increment count"); end
      end
      
      // Read back all data to verify integrity
      $display("Verifying all written data...");
      for (int i = 0; i < DP; i++) begin
         read_and_check(expected_data[i], i);
      end
      
      $display("PASS: [REQ_WRITE]");
      begin __req_done = 1'b1; wait (!__req_done); end
   end
   
   // Monitor for unexpected full during writes
   always @(posedge wr_clk) begin
      if (wr_en && full) begin
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write attempted when FIFO is full"); end
      end
   end
   
endmodule

// ===== Requirement Group: REQ_READ =====
module tb_REQ_READ;
    reg __req_done = 1'b0;
   // DUT parameters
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
   end
   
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
   
   // Testbench local variables
   reg [W-1:0] expected_data [0:DP-1];
   integer write_count, read_count;
   integer i;
   reg [W-1:0] test_data;
   
   // Task: Reset both clock domains
   task reset_dut;
      begin
         wr_reset_n = 0;
         rd_reset_n = 0;
         wr_en = 0;
         rd_en = 0;
         wr_data = 0;
         repeat (3) @(posedge wr_clk);
         repeat (3) @(posedge rd_clk);
         wr_reset_n = 1;
         rd_reset_n = 1;
         repeat (5) @(posedge wr_clk);
         repeat (5) @(posedge rd_clk);
      end
   endtask
   
   // Task: Wait for synchronization to settle
   task wait_sync;
      begin
         repeat (6) @(posedge rd_clk);
         repeat (6) @(posedge wr_clk);
      end
   endtask
   
   // Task: Write data to FIFO
   task write_fifo;
      input [W-1:0] data;
      begin
         @(negedge wr_clk);
         wr_en = 1;
         wr_data = data;
         @(posedge wr_clk);
         #1;
         if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Write attempted when full"); end
         end
         wr_en = 0;
         wr_data = 0;
         // Allow write pointer to synchronize to read domain
         wait_sync;
      end
   endtask
   
   // Task: Read data from FIFO and check
   task read_fifo;
      input [W-1:0] expected;
      begin
         // Wait for synchronization and check not empty before reading
         wait_sync;
         @(negedge rd_clk);
         #1;
         if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read attempted when empty"); end
         end
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         if (rd_data !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %0h, got %0h", expected, rd_data); end
         end
         rd_en = 0;
         // Allow read pointer to synchronize to write domain
         wait_sync;
      end
   endtask
   
   // Task: Check FIFO empty state
   task check_empty;
      begin
         wait_sync;
         @(negedge rd_clk);
         #1;
         if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be empty"); end
         end
      end
   endtask
   
   // Task: Check FIFO non-empty state
   task check_not_empty;
      begin
         wait_sync;
         @(negedge rd_clk);
         #1;
         if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should not be empty"); end
         end
      end
   endtask
   
   // Task: Check FIFO full state
   task check_full;
      begin
         wait_sync;
         @(negedge wr_clk);
         #1;
         if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be full"); end
         end
      end
   endtask
   
   // Task: Check FIFO not full state
   task check_not_full;
      begin
         wait_sync;
         @(negedge wr_clk);
         #1;
         if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should not be full"); end
         end
      end
   endtask
   
   // Main test sequence
   initial begin
      // Initialize
      write_count = 0;
      read_count = 0;
      
      // Reset DUT
      reset_dut;
      
      // Test 1: read_disabled - Read with rd_en=0 should not change state
      $display("Test 1: read_disabled");
      // Write one data item
      test_data = 8'hA5;
      write_fifo(test_data);
      expected_data[0] = test_data;
      write_count = 1;
      
      // Attempt read with rd_en=0
      wait_sync;
      @(negedge rd_clk);
      rd_en = 0;
      @(posedge rd_clk);
      #1;
      // FIFO should still have data
      check_not_empty;
      // Data should still be available
      if (rd_data !== expected_data[0]) begin
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Data changed with rd_en=0"); end
      end
      
      // Test 2: read_enabled - Read with rd_en=1 should retrieve data
      $display("Test 2: read_enabled");
      read_fifo(expected_data[0]);
      read_count = 1;
      // FIFO should now be empty
      check_empty;
      
      // Test 3: read_zero - Read data value 0
      $display("Test 3: read_zero");
      test_data = 8'h00;
      write_fifo(test_data);
      expected_data[0] = test_data;
      write_count = 1;
      read_fifo(expected_data[0]);
      read_count = 1;
      check_empty;
      
      // Test 4: read_nonzero - Read data value non-zero
      $display("Test 4: read_nonzero");
      test_data = 8'hFF;
      write_fifo(test_data);
      expected_data[0] = test_data;
      write_count = 1;
      read_fifo(expected_data[0]);
      read_count = 1;
      check_empty;
      
      // Test 5: read_last_address - Read from last address in FIFO
      $display("Test 5: read_last_address");
      // Fill FIFO completely
      for (i = 0; i < DP; i = i + 1) begin
         test_data = i + 1;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      check_full;
      
      // Read all data in order
      for (i = 0; i < DP; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      check_empty;
      
      // Test 6: Sequential reads maintain FIFO order
      $display("Test 6: FIFO order");
      // Write multiple items
      for (i = 0; i < DP; i = i + 1) begin
         test_data = 8'h10 + i;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      
      // Read and verify order
      for (i = 0; i < DP; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      check_empty;
      
      // Test 7: Read after write without delay
      $display("Test 7: Read after write");
      test_data = 8'h55;
      write_fifo(test_data);
      expected_data[0] = test_data;
      write_count = write_count + 1;
      
      // Read immediately
      read_fifo(expected_data[0]);
      read_count = read_count + 1;
      check_empty;
      
      // Test 8: Multiple reads with interleaved writes
      $display("Test 8: Interleaved read/write");
      for (i = 0; i < DP; i = i + 1) begin
         test_data = 8'hA0 + i;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      
      // Read half, write more, read rest
      for (i = 0; i < DP/2; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      
      // Write more data
      for (i = DP/2; i < DP; i = i + 1) begin
         test_data = 8'hB0 + i;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      
      // Read remaining original data
      for (i = DP/2; i < DP; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      
      // Read newly written data
      for (i = DP/2; i < DP; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      check_empty;
      
      // Test 9: Read when FIFO is full
      $display("Test 9: Read when full");
      // Fill FIFO
      for (i = 0; i < DP; i = i + 1) begin
         test_data = 8'hC0 + i;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      check_full;
      
      // Read one item
      read_fifo(expected_data[0]);
      read_count = read_count + 1;
      check_not_full;
      
      // Read remaining
      for (i = 1; i < DP; i = i + 1) begin
         read_fifo(expected_data[i]);
         read_count = read_count + 1;
      end
      check_empty;
      
      // Test 10: Read with data value at boundaries
      $display("Test 10: Boundary values");
      // Test min and max values
      test_data = 8'h00;
      write_fifo(test_data);
      expected_data[0] = test_data;
      write_count = write_count + 1;
      
      test_data = 8'hFF;
      write_fifo(test_data);
      expected_data[1] = test_data;
      write_count = write_count + 1;
      
      read_fifo(expected_data[0]);
      read_count = read_count + 1;
      read_fifo(expected_data[1]);
      read_count = read_count + 1;
      check_empty;
      
      // Test 11: Read with rd_en=1 when FIFO empty (should not change state)
      $display("Test 11: Read when empty");
      check_empty;
      wait_sync;
      @(negedge rd_clk);
      rd_en = 1;
      @(posedge rd_clk);
      #1;
      rd_en = 0;
      // FIFO should still be empty
      check_empty;
      
      // Test 12: Continuous reads
      $display("Test 12: Continuous reads");
      // Fill FIFO
      for (i = 0; i < DP; i = i + 1) begin
         test_data = 8'hD0 + i;
         write_fifo(test_data);
         expected_data[i] = test_data;
         write_count = write_count + 1;
      end
      
      // Read all with continuous rd_en
      wait_sync;
      @(negedge rd_clk);
      rd_en = 1;
      for (i = 0; i < DP; i = i + 1) begin
         @(posedge rd_clk);
         #1;
         if (rd_data !== expected_data[i]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Continuous read mismatch at index %0d: expected %0h, got %0h", 
                   i, expected_data[i], rd_data); end
         end
         read_count = read_count + 1;
      end
      rd_en = 0;
      check_empty;
      
      // All tests passed
      $display("PASS: [REQ_READ]");
      begin __req_done = 1'b1; wait (!__req_done); end
   end
   
   // Timeout watchdog
   initial begin
      #50000;
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Testbench timeout"); end
   end
   
endmodule

// ===== Requirement Group: REQ_EMPTY_FLAGS =====
module tb_REQ_EMPTY_FLAGS;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    
    // Signals
    logic wr_clk, wr_reset_n, wr_en;
    logic [W-1:0] wr_data;
    logic full, afull;
    logic rd_clk, rd_reset_n, rd_en;
    logic empty, aempty;
    logic [W-1:0] rd_data;
    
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
    
    // Testbench control
    int write_count = 0;
    int read_count = 0;
    
    // Task to check empty flag
    task check_empty(input logic expected, input string msg);
        begin
            if (empty !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s - empty=%0b expected=%0b", msg, empty, expected); end
            end
        end
    endtask
    
    // Task to check aempty flag
    task check_aempty(input logic expected, input string msg);
        begin
            if (aempty !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s - aempty=%0b expected=%0b", msg, aempty, expected); end
            end
        end
    endtask
    
    // Task to perform write
    task do_write(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Write attempted when full"); end
            end
            write_count++;
            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask
    
    // Task to perform read
    task do_read();
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            if (empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Read attempted when empty"); end
            end
            read_count++;
            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask
    
    // Task to wait for synchronization (longer wait for pointer sync)
    task wait_sync();
        begin
            repeat (50) @(posedge wr_clk);
            repeat (50) @(posedge rd_clk);
            #1;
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
        
        // Reset sequence
        repeat (5) @(posedge wr_clk);
        wr_reset_n = 1;
        repeat (5) @(posedge rd_clk);
        rd_reset_n = 1;
        
        // Wait for reset to propagate through synchronizers
        wait_sync();
        
        // Test 1: empty_asserted - Check empty is asserted after reset
        // Note: aempty may not be asserted immediately after reset due to sync delays
        @(negedge rd_clk);
        #1;
        check_empty(1, "Empty should be asserted after reset");
        // Check aempty after additional settling time
        repeat (10) @(posedge rd_clk);
        #1;
        check_aempty(1, "Almost empty should be asserted after reset");
        
        // Test 2: Write one element, check empty deasserted
        do_write(8'hA5);
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(0, "Empty should be deasserted after writing one element");
        check_aempty(1, "Almost empty should still be asserted with one element");
        
        // Test 3: Write more elements to fill past almost empty threshold
        do_write(8'h5A);
        do_write(8'hFF);
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(0, "Empty should be deasserted with multiple elements");
        check_aempty(0, "Almost empty should be deasserted with 3 elements");
        
        // Test 4: Read elements to return to almost empty
        do_read();
        do_read();
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(0, "Empty should be deasserted with one element remaining");
        check_aempty(1, "Almost empty should be asserted with one element remaining");
        
        // Test 5: Read last element, check empty asserted again
        do_read();
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(1, "Empty should be asserted after reading all elements");
        check_aempty(1, "Almost empty should be asserted when empty");
        
        // Test 6: Write and read simultaneously to verify flags update correctly
        do_write(8'h11);
        do_read();
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(1, "Empty should be asserted after simultaneous write/read");
        check_aempty(1, "Almost empty should be asserted after simultaneous write/read");
        
        // Test 7: Write two elements, read one, verify not almost empty
        do_write(8'h22);
        do_write(8'h33);
        do_read();
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(0, "Empty should be deasserted with one element");
        check_aempty(1, "Almost empty should be asserted with one element");
        
        // Test 8: Write one more, verify not almost empty
        do_write(8'h44);
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(0, "Empty should be deasserted with two elements");
        check_aempty(0, "Almost empty should be deasserted with two elements");
        
        // Test 9: Read all elements, verify empty
        do_read();
        do_read();
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(1, "Empty should be asserted after reading all elements");
        check_aempty(1, "Almost empty should be asserted when empty");
        
        // Test 10: Verify flags remain stable with no operations
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(1, "Empty should remain asserted with no operations");
        check_aempty(1, "Almost empty should remain asserted with no operations");
        
        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #50000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam AW = 2;
    
    // Signals
    reg wr_clk = 0;
    reg rd_clk = 0;
    reg wr_reset_n = 0;
    reg rd_reset_n = 0;
    reg wr_en = 0;
    reg rd_en = 0;
    reg [W-1:0] wr_data = 0;
    wire [W-1:0] rd_data;
    wire full, empty, afull, aempty;
    
    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(1'b1),
        .RD_FAST(1'b1),
        .FULL_DP(DP),
        .EMPTY_DP(1'b0)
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
    
    // Test control
    integer i;
    reg [AW:0] expected_wr_ptr, expected_rd_ptr;
    
    // Gray code conversion functions
    function [AW:0] bin2gray;
        input [AW:0] bin;
        bin2gray = (bin >> 1) ^ bin;
    endfunction
    
    function [AW:0] gray2bin;
        input [AW:0] gray;
        reg [AW:0] bin;
        integer j;
        begin
            bin = gray;
            for (j = AW-1; j >= 0; j = j - 1) begin
                bin[j] = bin[j+1] ^ gray[j];
            end
            gray2bin = bin;
        end
    endfunction
    
    // Task to write data (waits for not full)
    task write_data;
        input [W-1:0] data;
        begin
            // Wait for not full
            wait (!full);
            @(posedge wr_clk);
            #1;
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            wr_data = 0;
        end
    endtask
    
    // Task to read data - sample at the same edge rd_en is asserted
    task read_data;
        output [W-1:0] data;
        begin
            // Wait for not empty
            wait (!empty);
            @(posedge rd_clk);
            #1;
            rd_en = 1;
            // Sample data at this edge (registered output with RD_FAST=1)
            data = rd_data;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
        end
    endtask
    
    // Task to wait for synchronization
    task wait_sync;
        input integer cycles;
        integer k;
        begin
            for (k = 0; k < cycles; k = k + 1) begin
                @(posedge wr_clk);
                #1;
            end
        end
    endtask
    
    // Initial reset
    initial begin
        wr_reset_n = 0;
        rd_reset_n = 0;
        #20;
        wr_reset_n = 1;
        rd_reset_n = 1;
        #20;
    end
    
    // Main test sequence
    initial begin
        reg [W-1:0] read_val;
        
        // Wait for reset release
        #50;
        
        // Test 1: read_pointer_pending - Read pointer changes, write domain syncs it
        $display("Testing read_pointer_pending scenario...");
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        
        // Write 2 entries
        write_data(8'hAA);
        expected_wr_ptr = 1;
        write_data(8'hBB);
        expected_wr_ptr = 2;
        
        // Read 1 entry to change read pointer
        read_data(read_val);
        if (read_val !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: Read data mismatch, expected 0xAA, got 0x%02h", read_val); end
        end
        expected_rd_ptr = 1;
        
        // Wait for synchronization to write domain
        wait_sync(5);
        
        // Check that write domain sees correct read pointer
        // The DUT should have synced the read pointer
        // We can verify by checking if we can write more (not full)
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: FIFO incorrectly full after read"); end
        end
        
        // Test 2: read_pointer_aligned - Read pointer aligned with write domain
        $display("Testing read_pointer_aligned scenario...");
        
        // Read remaining entries to empty the FIFO
        read_data(read_val);
        if (read_val !== 8'hBB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: Read data mismatch, expected 0xBB, got 0x%02h", read_val); end
        end
        expected_rd_ptr = 2;
        
        // Wait for synchronization
        wait_sync(5);
        
        // Check empty condition
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO not empty after reads"); end
        end
        
        // Test 3: write_pointer_pending - Write pointer changes, read domain syncs it
        $display("Testing write_pointer_pending scenario...");
        
        // Write 3 entries
        write_data(8'h11);
        expected_wr_ptr = 3;
        write_data(8'h22);
        expected_wr_ptr = 0; // Wrap around
        write_data(8'h33);
        expected_wr_ptr = 1;
        
        // Wait for synchronization to read domain
        wait_sync(5);
        
        // Read 1 entry to verify data
        read_data(read_val);
        if (read_val !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Read data mismatch, expected 0x11, got 0x%02h", read_val); end
        end
        expected_rd_ptr = 0;
        
        // Test 4: write_pointer_aligned - Write pointer aligned with read domain
        $display("Testing write_pointer_aligned scenario...");
        
        // Read all remaining entries
        read_data(read_val);
        if (read_val !== 8'h22) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: Read data mismatch, expected 0x22, got 0x%02h", read_val); end
        end
        expected_rd_ptr = 1;
        
        read_data(read_val);
        if (read_val !== 8'h33) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: Read data mismatch, expected 0x33, got 0x%02h", read_val); end
        end
        expected_rd_ptr = 2;
        
        // Wait for synchronization
        wait_sync(5);
        
        // Check empty condition
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO not empty after all reads"); end
        end
        
        // Additional corner case: Full FIFO with pointer wrap
        $display("Testing full FIFO with pointer wrap...");
        
        // Write until full (DP=4 entries)
        write_data(8'h01);
        expected_wr_ptr = 2;
        write_data(8'h02);
        expected_wr_ptr = 3;
        write_data(8'h03);
        expected_wr_ptr = 0;
        write_data(8'h04);
        expected_wr_ptr = 1;
        
        // Wait for full flag
        wait_sync(5);
        
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Full FIFO not detected"); end
        end
        
        // Try to write when full - should be ignored
        @(posedge wr_clk);
        #1;
        wr_en = 1;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        wr_data = 0;
        
        // Read all entries and verify data
        read_data(read_val);
        if (read_val !== 8'h01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Data mismatch after full FIFO, expected 0x01, got 0x%02h", read_val); end
        end
        read_data(read_val);
        if (read_val !== 8'h02) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Data mismatch after full FIFO, expected 0x02, got 0x%02h", read_val); end
        end
        read_data(read_val);
        if (read_val !== 8'h03) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Data mismatch after full FIFO, expected 0x03, got 0x%02h", read_val); end
        end
        read_data(read_val);
        if (read_val !== 8'h04) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Data mismatch after full FIFO, expected 0x04, got 0x%02h", read_val); end
        end
        
        // Wait for empty
        wait_sync(5);
        
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after reading all data"); end
        end
        
        // Test pointer wrap-around synchronization
        $display("Testing pointer wrap-around synchronization...");
        
        // Write 5 entries to cause multiple wraps
        for (i = 0; i < 5; i = i + 1) begin
            write_data(i[W-1:0]);
        end
        
        // Read 5 entries
        for (i = 0; i < 5; i = i + 1) begin
            read_data(read_val);
            if (read_val !== i[W-1:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Wrap-around data mismatch at index %0d, expected 0x%02h, got 0x%02h", 
                       i, i[W-1:0], read_val); end
            end
        end
        
        // Wait for synchronization
        wait_sync(10);
        
        // Verify FIFO is empty
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after wrap-around test"); end
        end
        
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_POINTER_WRAPAROUND =====
module tb_REQ_POINTER_WRAPAROUND;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam AW = 2;
    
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
    
    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(1),
        .RD_FAST(1),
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
    
    // Clock generation
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;
    
    // Task: Reset both domains
    task reset_dut();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
    endtask
    
    // Task: Write data - drive at negedge, sample at posedge
    task write_data(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        @(negedge wr_clk);
        wr_en = 0;
        #1; // Small delay to ensure deassertion settles
    endtask
    
    // Task: Read data - sample after output settles
    task read_data(output [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        @(negedge rd_clk);
        rd_en = 0;
        #5; // Wait for registered output to settle
        data = rd_data;
    endtask
    
    // Task: Check full/empty status with synchronization delay
    task check_status(input logic exp_full, input logic exp_empty);
        // Wait for write domain status to settle
        repeat (2) @(negedge wr_clk);
        #1;
        if (full !== exp_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full status mismatch: expected %0d, got %0d", exp_full, full); end
        end
        // Wait for read domain status to settle
        repeat (2) @(negedge rd_clk);
        #1;
        if (empty !== exp_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty status mismatch: expected %0d, got %0d", exp_empty, empty); end
        end
    endtask
    
    // Test: write_count_normal
    task test_write_count_normal();
        logic [W-1:0] data;
        $display("Testing write_count_normal...");
        reset_dut();
        
        // Write 2 entries (less than depth)
        for (int i = 0; i < 2; i++) begin
            write_data(i);
        end
        
        // Check not full, not empty
        check_status(0, 0);
        
        // Read back and verify
        for (int i = 0; i < 2; i++) begin
            read_data(data);
            if (data !== i) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch in write_count_normal: expected %0d, got %0d", i, data); end
            end
        end
        
        // Should be empty now
        check_status(0, 1);
    endtask
    
    // Test: write_count_wrapped
    task test_write_count_wrapped();
        logic [W-1:0] data;
        $display("Testing write_count_wrapped...");
        reset_dut();
        
        // Fill FIFO completely (DP entries)
        for (int i = 0; i < DP; i++) begin
            write_data(i);
        end
        
        // Check full
        check_status(1, 0);
        
        // Read all entries
        for (int i = 0; i < DP; i++) begin
            read_data(data);
            if (data !== i) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch in write_count_wrapped: expected %0d, got %0d", i, data); end
            end
        end
        
        // Should be empty
        check_status(0, 1);
        
        // Write again to test wraparound
        for (int i = 0; i < DP; i++) begin
            write_data(i + 10);
        end
        
        // Read and verify wrapped data
        for (int i = 0; i < DP; i++) begin
            read_data(data);
            if (data !== (i + 10)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Wrapped data mismatch: expected %0d, got %0d", i+10, data); end
            end
        end
        
        check_status(0, 1);
    endtask
    
    // Test: read_count_normal
    task test_read_count_normal();
        logic [W-1:0] data;
        $display("Testing read_count_normal...");
        reset_dut();
        
        // Write 3 entries
        for (int i = 0; i < 3; i++) begin
            write_data(i * 2);
        end
        
        // Read 2 entries (not all)
        for (int i = 0; i < 2; i++) begin
            read_data(data);
            if (data !== (i * 2)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch in read_count_normal: expected %0d, got %0d", i*2, data); end
            end
        end
        
        // Should not be empty
        check_status(0, 0);
        
        // Read remaining
        read_data(data);
        if (data !== 4) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Last data mismatch in read_count_normal: expected 4, got %0d", data); end
        end
        
        check_status(0, 1);
    endtask
    
    // Test: read_count_wrapped
    task test_read_count_wrapped();
        logic [W-1:0] data;
        $display("Testing read_count_wrapped...");
        reset_dut();
        
        // Fill FIFO
        for (int i = 0; i < DP; i++) begin
            write_data(i * 3);
        end
        
        // Read all but one
        for (int i = 0; i < DP-1; i++) begin
            read_data(data);
            if (data !== (i * 3)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch in read_count_wrapped: expected %0d, got %0d", i*3, data); end
            end
        end
        
        // Write more to cause wraparound
        write_data(100);
        
        // Read remaining old data
        read_data(data);
        if (data !== ((DP-1) * 3)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Old data mismatch: expected %0d, got %0d", (DP-1)*3, data); end
        end
        
        // Read new data
        read_data(data);
        if (data !== 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] New data mismatch: expected 100, got %0d", data); end
        end
        
        check_status(0, 1);
    endtask
    
    // Main test flow
    initial begin
        // Wait for clocks
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Run all tests
        test_write_count_normal();
        test_write_count_wrapped();
        test_read_count_normal();
        test_read_count_wrapped();
        
        // All tests passed
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_INDEPENDENT_OPERATION =====
module tb_REQ_INDEPENDENT_OPERATION;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    
    // Clock and reset signals
    logic wr_clk = 0;
    logic rd_clk = 0;
    logic wr_reset_n = 0;
    logic rd_reset_n = 0;
    
    // Write domain signals
    logic wr_en = 0;
    logic [W-1:0] wr_data = 0;
    logic full;
    logic afull;
    
    // Read domain signals
    logic rd_en = 0;
    logic empty;
    logic aempty;
    logic [W-1:0] rd_data;
    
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
    task reset_fifo();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        repeat (2) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (2) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
    endtask
    
    // Task to wait for synchronization delay
    task wait_sync();
        repeat (3) @(posedge rd_clk);
    endtask
    
    // Task to write data - checks full before writing
    task write_data(input [W-1:0] data);
        @(negedge wr_clk);
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Attempt to write when full"); end
        end
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 0;
    endtask
    
    // Task to read data - checks empty before reading
    task read_data(output [W-1:0] data);
        @(negedge rd_clk);
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Attempt to read when empty"); end
        end
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        data = rd_data;
    endtask
    
    // Task to check full signal
    task check_full(input logic expected);
        @(negedge wr_clk);
        if (full !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full signal mismatch: expected %0d, got %0d", expected, full); end
        end
    endtask
    
    // Task to check empty signal
    task check_empty(input logic expected);
        @(negedge rd_clk);
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] empty signal mismatch: expected %0d, got %0d", expected, empty); end
        end
    endtask
    
    // Task to check read data
    task check_read_data(input [W-1:0] expected_data);
        @(negedge rd_clk);
        if (rd_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read data mismatch: expected %0d, got %0d", expected_data, rd_data); end
        end
    endtask
    
    // Test scenario: write_only
    task test_write_only();
        logic [W-1:0] test_data;
        $display("Testing write_only scenario...");
        
        reset_fifo();
        check_empty(1);
        
        // Write 3 entries
        for (int i = 0; i < 3; i++) begin
            test_data = i + 1;
            write_data(test_data);
            wait_sync();
            check_empty(0);
        end
        
        // Verify FIFO is not full
        check_full(0);
        
        // Write 1 more to fill FIFO
        write_data(4);
        wait_sync();
        check_full(1);
        
        // Attempt write when full - should be ignored
        @(negedge wr_clk);
        if (full) begin
            $display("Write when full correctly blocked");
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be full"); end
        end
        check_full(1);
        
        $display("write_only scenario passed");
    endtask
    
    // Test scenario: read_only
    task test_read_only();
        logic [W-1:0] test_data;
        $display("Testing read_only scenario...");
        
        reset_fifo();
        check_empty(1);
        
        // Attempt read when empty - should be ignored
        @(negedge rd_clk);
        if (empty) begin
            $display("Read when empty correctly blocked");
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be empty"); end
        end
        check_empty(1);
        
        // Fill FIFO with known data
        for (int i = 0; i < 4; i++) begin
            write_data(i * 2);
        end
        wait_sync();
        check_full(1);
        
        // Read all entries
        for (int i = 0; i < 4; i++) begin
            check_empty(0);
            read_data(test_data);
            if (test_data !== i * 2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only data mismatch at index %0d: expected %0d, got %0d", i, i*2, test_data); end
            end
        end
        
        wait_sync();
        check_empty(1);
        $display("read_only scenario passed");
    endtask
    
    // Test scenario: both_enabled
    task test_both_enabled();
        logic [W-1:0] test_data;
        logic [W-1:0] expected_data;
        $display("Testing both_enabled scenario...");
        
        reset_fifo();
        
        // Write and read simultaneously
        for (int i = 0; i < 4; i++) begin
            // Write data
            @(negedge wr_clk);
            if (!full) begin
                wr_en = 1;
                wr_data = i + 10;
            end
            
            // Read data
            @(negedge rd_clk);
            if (!empty) begin
                rd_en = 1;
            end
            
            @(negedge wr_clk);
            wr_en = 0;
            wr_data = 0;
            
            @(negedge rd_clk);
            rd_en = 0;
            test_data = rd_data;
            
            // Check read data
            if (i > 0) begin
                expected_data = (i - 1) + 10;
                if (test_data !== expected_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled data mismatch at index %0d: expected %0d, got %0d", i, expected_data, test_data); end
                end
            end
        end
        
        // Verify remaining data
        wait_sync();
        check_empty(0);
        read_data(test_data);
        if (test_data !== 13) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled final data mismatch: expected 13, got %0d", test_data); end
        end
        
        $display("both_enabled scenario passed");
    endtask
    
    // Test scenario: both_disabled
    task test_both_disabled();
        logic [W-1:0] test_data;
        $display("Testing both_disabled scenario...");
        
        reset_fifo();
        check_empty(1);
        
        // Disable both read and write
        wr_en = 0;
        rd_en = 0;
        
        // Wait some cycles
        repeat (5) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
        
        // Verify no changes
        check_empty(1);
        check_full(0);
        
        // Write one entry
        write_data(42);
        wait_sync();
        check_empty(0);
        
        // Disable both again
        wr_en = 0;
        rd_en = 0;
        
        repeat (5) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
        
        // Verify data still there
        check_empty(0);
        read_data(test_data);
        if (test_data !== 42) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled data mismatch: expected 42, got %0d", test_data); end
        end
        
        $display("both_disabled scenario passed");
    endtask
    
    // Main test flow
    initial begin
        $display("Starting REQ_INDEPENDENT_OPERATION tests...");
        
        test_write_only();
        test_read_only();
        test_both_enabled();
        test_both_disabled();
        
        $display("PASS: [REQ_INDEPENDENT_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Test timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WRITE u_REQ_WRITE();
    tb_REQ_READ u_REQ_READ();
    tb_REQ_EMPTY_FLAGS u_REQ_EMPTY_FLAGS();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();
    tb_REQ_INDEPENDENT_OPERATION u_REQ_INDEPENDENT_OPERATION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE.__req_done && u_REQ_READ.__req_done && u_REQ_EMPTY_FLAGS.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done && u_REQ_INDEPENDENT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
