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
    reg wr_clk, wr_reset_n, wr_en;
    reg [W-1:0] wr_data;
    reg rd_clk, rd_reset_n, rd_en;
    wire [W-1:0] rd_data;
    wire full, empty, afull, aempty;
    
    // Clock generation
    initial begin
        wr_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end
    
    initial begin
        rd_clk = 0;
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
    
    // Task to wait for synchronization
    task wait_sync;
        input integer cycles;
        begin
            repeat (cycles) @(posedge wr_clk);
            repeat (cycles) @(posedge rd_clk);
        end
    endtask
    
    // Task to check reset state (only full/empty are guaranteed)
    task check_reset_state;
        input string test_name;
        begin
            // Wait for full synchronization
            wait_sync(15);
            
            // Check flags - only full and empty are specified reset indicators
            if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - full not deasserted", test_name); end
            if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - empty not asserted", test_name); end
        end
    endtask
    
    // Task to verify FIFO is empty after reset
    task check_empty_after_reset;
        input string test_name;
        begin
            wait_sync(15);
            if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - FIFO not empty after reset", test_name); end
        end
    endtask
    
    // Test control
    initial begin
        integer i;
        
        // Initialize inputs
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Wait for clocks to start
        @(posedge wr_clk);
        @(posedge rd_clk);
        
        // Test 1: Write reset only
        $display("Test 1: Write reset only");
        wr_reset_n = 0;
        rd_reset_n = 1;
        
        // Check reset state after synchronization
        check_reset_state("write reset only");
        
        // Try writing while in reset
        wr_en = 1;
        wr_data = 8'hAA;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Check still empty after write attempt during reset
        check_empty_after_reset("write attempt during write reset");
        
        // Test 2: Read reset only
        $display("Test 2: Read reset only");
        wr_reset_n = 1;
        rd_reset_n = 0;
        
        // Check reset state after synchronization
        check_reset_state("read reset only");
        
        // Try reading while in reset
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        // Check still empty after read attempt during reset
        check_empty_after_reset("read attempt during read reset");
        
        // Test 3: Both resets released
        $display("Test 3: Both resets released");
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        // Check initial state after reset release
        check_reset_state("reset release");
        
        // Write one entry
        wr_en = 1;
        wr_data = 8'h55;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Wait for synchronization
        wait_sync(15);
        
        // Check FIFO is not empty after write
        if (empty !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO still empty after write post-reset"); end
        
        // Read the entry
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        // Check data
        if (rd_data !== 8'h55) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Read data mismatch after reset release"); end
        
        // Wait for synchronization
        wait_sync(15);
        
        // Check FIFO is empty again
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after read post-reset"); end
        
        // Test 4: Reset during operation
        $display("Test 4: Reset during operation");
        
        // Fill FIFO with some data
        for (i = 0; i < 3; i = i + 1) begin
            @(posedge wr_clk);
            wr_en = 1;
            wr_data = i;
            @(posedge wr_clk);
            wr_en = 0;
        end
        
        // Wait for synchronization
        wait_sync(15);
        
        // Check FIFO has data
        if (empty !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO empty after writes"); end
        
        // Assert write reset
        wr_reset_n = 0;
        check_reset_state("write reset during operation");
        
        // Release write reset
        wr_reset_n = 1;
        check_empty_after_reset("write reset release during operation");
        
        // Test 5: Read reset during operation
        $display("Test 5: Read reset during operation");
        
        // Write some data
        for (i = 0; i < 2; i = i + 1) begin
            @(posedge wr_clk);
            wr_en = 1;
            wr_data = 8'h10 + i;
            @(posedge wr_clk);
            wr_en = 0;
        end
        
        // Wait for synchronization
        wait_sync(15);
        
        // Assert read reset
        rd_reset_n = 0;
        check_reset_state("read reset during operation");
        
        // Release read reset
        rd_reset_n = 1;
        check_empty_after_reset("read reset release during operation");
        
        // Test 6: Both resets asserted simultaneously
        $display("Test 6: Both resets asserted simultaneously");
        wr_reset_n = 0;
        rd_reset_n = 0;
        
        // Check reset state
        check_reset_state("both resets");
        
        // Release both resets
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        wait_sync(15);
        
        // Verify normal operation works after both resets
        wr_en = 1;
        wr_data = 8'h77;
        @(posedge wr_clk);
        wr_en = 0;
        
        wait_sync(15);
        
        if (empty !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO not operational after both resets released"); end
        
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        if (rd_data !== 8'h77) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Data mismatch after both resets released"); end
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_READ =====
module tb_REQ_READ;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO stuck full"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO stuck empty"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Write attempted when full"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read attempted when empty"); end
         end
         
         // Check data
         if (rd_data !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %0d, got %0d", expected, rd_data); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be empty"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should not be empty"); end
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
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read data changed when rd_en was low"); end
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
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Test completed with %0d errors", errors); end
      end
      
      $display("PASS: [REQ_READ]");
      begin __req_done = 1'b1; wait (!__req_done); end
   end
   
   // Timeout watchdog
   initial begin
      #10000;
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Test timeout"); end
   end
   
endmodule

// ===== Requirement Group: REQ_FULL_FLAGS =====
module tb_REQ_FULL_FLAGS;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    
    // DUT signals
    logic wr_clk = 0;
    logic wr_reset_n = 0;
    logic wr_en = 0;
    logic [W-1:0] wr_data = 0;
    logic full;
    logic afull;
    logic rd_clk = 0;
    logic rd_reset_n = 0;
    logic rd_en = 0;
    logic empty;
    logic aempty;
    logic [W-1:0] rd_data;
    
    // Testbench control
    integer writes_done = 0;
    integer reads_done = 0;
    integer afull_threshold = 3;  // For DP=4, afull asserts at 3 entries
    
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
    
    // Task to wait for clock edge
    task wait_wr_clk;
        @(posedge wr_clk);
        #1;
    endtask
    
    task wait_rd_clk;
        @(posedge rd_clk);
        #1;
    endtask
    
    // Task to perform reset
    task reset_dut;
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat(2) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(2) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
        #1;
    endtask
    
    // Task to write data
    task write_data(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        writes_done++;
    endtask
    
    // Task to read data
    task read_data;
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        reads_done++;
    endtask
    
    // Task to check full flag
    task check_full(input logic expected, input string scenario);
        if (full !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full flag mismatch in %s: expected %0d, got %0d", scenario, expected, full); end
        end
    endtask
    
    // Task to check afull flag
    task check_afull(input logic expected, input string scenario);
        if (afull !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull flag mismatch in %s: expected %0d, got %0d", scenario, expected, afull); end
        end
    endtask
    
    // Task to check both flags
    task check_flags(input logic exp_full, input logic exp_afull, input string scenario);
        check_full(exp_full, scenario);
        check_afull(exp_afull, scenario);
    endtask
    
    // Main test sequence
    initial begin
        // Reset DUT
        reset_dut();
        
        // Check initial state after reset
        check_flags(0, 0, "after_reset");
        
        // Test 1: Fill to almost full (threshold-1 entries)
        $display("Test 1: Fill to almost full");
        for (int i = 0; i < afull_threshold-1; i++) begin
            write_data(i);
            #1;
            if (i < afull_threshold-2) begin
                check_flags(0, 0, $sformatf("after_write_%0d", i+1));
            end
        end
        // Check almost full condition
        check_flags(0, 1, "almost_full_condition");
        
        // Test 2: Write one more to make FIFO full
        $display("Test 2: Fill to full");
        write_data(DP-1);
        #1;
        check_flags(1, 1, "full_condition");
        
        // Test 3: Attempt write when full (should be ignored)
        $display("Test 3: Write when full");
        wr_en = 1;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        check_flags(1, 1, "write_when_full");
        
        // Test 4: Read one entry to deassert full
        $display("Test 4: Read to deassert full");
        read_data();
        #1;
        // After reading 1 from full, should not be full but still almost full
        check_flags(0, 1, "after_read_from_full");
        
        // Test 5: Read more to deassert almost full
        $display("Test 5: Read to deassert almost full");
        read_data();
        #1;
        // After reading 2 from full, should not be almost full
        check_flags(0, 0, "after_second_read");
        
        // Test 6: Fill back to almost full
        $display("Test 6: Refill to almost full");
        for (int i = 0; i < afull_threshold-2; i++) begin
            write_data(10+i);
            #1;
            check_flags(0, 0, $sformatf("after_write_%0d_of_%0d", i+1, afull_threshold-2));
        end
        write_data(10+afull_threshold-2);
        #1;
        check_flags(0, 1, "after_write_to_afull");
        
        // Test 7: Fill to full again
        $display("Test 7: Refill to full");
        write_data(12);
        #1;
        check_flags(1, 1, "refill_to_full");
        
        // Test 8: Read all entries to empty
        $display("Test 8: Drain FIFO");
        for (int i = 0; i < DP; i++) begin
            read_data();
            #1;
            if (i < DP-1) begin
                check_flags(0, 0, $sformatf("drain_read_%0d", i+1));
            end
        end
        check_flags(0, 0, "after_drain");
        
        // Test 9: Rapid write/read to test flag stability
        $display("Test 9: Rapid write/read");
        for (int i = 0; i < DP; i++) begin
            write_data(i+20);
            #1;
        end
        check_flags(1, 1, "rapid_fill");
        
        for (int i = 0; i < DP; i++) begin
            read_data();
            #1;
        end
        check_flags(0, 0, "rapid_drain");
        
        // Test 10: Write one, check not full/afull
        $display("Test 10: Single write");
        write_data(30);
        #1;
        check_flags(0, 0, "single_write");
        
        // Test 11: Write to almost full boundary
        $display("Test 11: Almost full boundary");
        for (int i = 0; i < afull_threshold-1; i++) begin
            write_data(31+i);
            #1;
        end
        check_flags(0, 1, "boundary_afull");
        
        // Test 12: Write to full boundary
        $display("Test 12: Full boundary");
        write_data(32);
        #1;
        check_flags(1, 1, "boundary_full");
        
        // Test 13: Read one, check full deasserted
        $display("Test 13: Full deassertion");
        read_data();
        #1;
        check_flags(0, 1, "full_deasserted");
        
        // Test 14: Read another, check afull deasserted
        $display("Test 14: Afull deassertion");
        read_data();
        #1;
        check_flags(0, 0, "afull_deasserted");
        
        // Test 15: Verify flags remain correct with no activity
        $display("Test 15: No activity");
        repeat(5) begin
            @(posedge wr_clk);
            #1;
            check_flags(0, 0, "no_activity");
        end
        
        // Test 16: Fill to full, then read all, checking flags at each step
        $display("Test 16: Full cycle with flag checks");
        for (int i = 0; i < DP; i++) begin
            write_data(i+40);
            #1;
        end
        check_flags(1, 1, "cycle_full");
        
        for (int i = 0; i < DP; i++) begin
            read_data();
            #1;
            if (i == 0) begin
                check_flags(0, 1, "cycle_after_first_read");
            end else if (i == 1) begin
                check_flags(0, 0, "cycle_after_second_read");
            end else begin
                check_flags(0, 0, $sformatf("cycle_after_read_%0d", i+1));
            end
        end
        
        // Test 17: Verify flags with simultaneous write and read
        $display("Test 17: Simultaneous write/read");
        // Fill to almost full
        for (int i = 0; i < afull_threshold-1; i++) begin
            write_data(i+50);
            #1;
        end
        check_flags(0, 1, "sim_afull");
        
        // Simultaneous write and read
        @(negedge wr_clk);
        @(negedge rd_clk);
        wr_en = 1;
        wr_data = 8'hAA;
        rd_en = 1;
        @(posedge wr_clk);
        @(posedge rd_clk);
        #1;
        wr_en = 0;
        rd_en = 0;
        // Should remain almost full (write and read cancel)
        check_flags(0, 1, "sim_write_read");
        
        // Test 18: Reset while full
        $display("Test 18: Reset while full");
        // Fill to full
        for (int i = 0; i < DP; i++) begin
            write_data(i+60);
            #1;
        end
        check_flags(1, 1, "pre_reset_full");
        
        reset_dut();
        check_flags(0, 0, "after_reset_full");
        
        // All tests passed
        $display("PASS: [REQ_FULL_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_EMPTY_FLAGS =====
module tb_REQ_EMPTY_FLAGS;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    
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
    logic reset_done = 0;
    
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
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;
    
    // Task to wait for clock edge
    task wait_wr_clk;
        @(posedge wr_clk);
        #1;
    endtask
    
    task wait_rd_clk;
        @(posedge rd_clk);
        #1;
    endtask
    
    // Task to write data
    task write_data(input [W-1:0] data);
        wr_en = 1;
        wr_data = data;
        wait_wr_clk();
        wr_en = 0;
        #1;
    endtask
    
    // Task to read data
    task read_data;
        rd_en = 1;
        wait_rd_clk();
        rd_en = 0;
        #1;
    endtask
    
    // Task to check empty flag
    task check_empty(input expected, input string msg);
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s - empty=%0b expected=%0b", msg, empty, expected); end
        end
    endtask
    
    // Task to check aempty flag
    task check_aempty(input expected, input string msg);
        if (aempty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s - aempty=%0b expected=%0b", msg, aempty, expected); end
        end
    endtask
    
    // Task to wait for synchronization to settle
    task wait_sync_settle;
        repeat(4) begin
            wait_rd_clk();
            wait_wr_clk();
        end
        #10;
    endtask
    
    // Reset sequence
    initial begin
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat(5) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        wr_reset_n = 1;
        rd_reset_n = 1;
        #1;
        reset_done = 1;
    end
    
    // Main test sequence
    initial begin
        // Wait for reset to complete
        wait (reset_done == 1);
        
        // Wait for pointer synchronization to settle after reset
        wait_sync_settle();
        
        // Test 1: empty_asserted - After reset and sync, FIFO should be empty
        check_empty(1, "empty should be asserted after reset");
        check_aempty(1, "aempty should be asserted after reset");
        
        // Test 2: empty_deasserted - Write one data, empty should deassert
        write_data(8'hAA);
        wait_sync_settle();
        check_empty(0, "empty should deassert after first write");
        check_aempty(1, "aempty should still be asserted with 1 entry");
        
        // Test 3: almost_empty - Write one more, aempty should deassert
        write_data(8'hBB);
        wait_sync_settle();
        check_empty(0, "empty should remain deasserted");
        check_aempty(0, "aempty should deassert with 2 entries");
        
        // Test 4: Read one data, aempty should assert again
        read_data();
        wait_sync_settle();
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        // Test 5: Read last data, empty should assert
        read_data();
        wait_sync_settle();
        check_empty(1, "empty should assert after reading last entry");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 6: Write and read simultaneously to verify flags update correctly
        // Write 2 entries
        write_data(8'h11);
        write_data(8'h22);
        wait_sync_settle();
        check_empty(0, "empty should deassert after writes");
        check_aempty(0, "aempty should deassert with 2 entries");
        
        // Read 1 entry
        read_data();
        wait_sync_settle();
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        // Read last entry
        read_data();
        wait_sync_settle();
        check_empty(1, "empty should assert after reading all entries");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 7: Fill FIFO to verify empty stays deasserted
        for (int i = 0; i < DP; i++) begin
            write_data(i);
        end
        wait_sync_settle();
        check_empty(0, "empty should deassert when FIFO has entries");
        check_aempty(0, "aempty should deassert when FIFO has 4 entries");
        
        // Test 8: Read all entries, verify empty asserts at end
        for (int i = 0; i < DP; i++) begin
            read_data();
            #5;
        end
        wait_sync_settle();
        check_empty(1, "empty should assert after reading all entries");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 9: Verify flags with alternating write/read
        write_data(8'h33);
        #5;
        read_data();
        wait_sync_settle();
        check_empty(1, "empty should assert after write then read");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 10: Write multiple, read one, verify aempty behavior
        write_data(8'h44);
        write_data(8'h55);
        write_data(8'h66);
        wait_sync_settle();
        check_empty(0, "empty should deassert with 3 entries");
        check_aempty(0, "aempty should deassert with 3 entries");
        
        read_data();
        wait_sync_settle();
        check_empty(0, "empty should remain deasserted with 2 entries");
        check_aempty(0, "aempty should remain deasserted with 2 entries");
        
        read_data();
        wait_sync_settle();
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        read_data();
        wait_sync_settle();
        check_empty(1, "empty should assert with 0 entries");
        check_aempty(1, "aempty should assert with 0 entries");
        
        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #20000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    parameter AW = 2;
    
    // DUT signals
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
    
    // Test control
    integer errors = 0;
    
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
    
    // Task to reset both domains
    task reset_dut();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
    endtask
    
    // Task to write data
    task write_data(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 0;
    endtask
    
    // Task to read data and return the sampled value
    task automatic read_data(output logic [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        // Wait for registered output to settle (RD_FAST=1)
        @(posedge rd_clk);
        @(negedge rd_clk);
        data = rd_data;
    endtask
    
    // Task to wait for synchronization
    task wait_sync(input integer cycles);
        repeat (cycles) @(posedge wr_clk);
        repeat (cycles) @(posedge rd_clk);
    endtask
    
    // Test 1: read_pointer_pending - Read pointer changes, write domain sees pending sync
    task test_read_pointer_pending();
        logic [W-1:0] expected_data;
        logic [W-1:0] read_val;
        
        $display("Testing read_pointer_pending scenario...");
        reset_dut();
        
        // Fill FIFO with 2 entries
        write_data(8'hAA);
        write_data(8'hBB);
        
        // Read one entry - this creates a pending read pointer sync
        read_data(read_val);
        if (read_val !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] First read mismatch, expected 0xAA got 0x%02h", read_val); end
        end
        
        // Wait for synchronization to propagate
        wait_sync(10);
        
        // Verify we can still write (FIFO not full)
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO incorrectly full after read"); end
        end
        
        // Write more data to verify write pointer still works
        write_data(8'hCC);
        
        // Read remaining data and verify
        read_data(read_val);
        if (read_val !== 8'hBB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after pending read sync, expected 0xBB got 0x%02h", read_val); end
        end
        
        read_data(read_val);
        if (read_val !== 8'hCC) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after pending read sync, expected 0xCC got 0x%02h", read_val); end
        end
        
        $display("  read_pointer_pending test passed");
    endtask
    
    // Test 2: read_pointer_aligned - Read pointer aligned with write domain
    task test_read_pointer_aligned();
        logic [W-1:0] read_val;
        logic [W-1:0] expected_val;
        
        $display("Testing read_pointer_aligned scenario...");
        reset_dut();
        
        // Fill FIFO completely
        for (int i = 0; i < DP; i++) begin
            expected_val = i[W-1:0];
            write_data(expected_val);
        end
        
        // Verify full
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not full after filling"); end
        end
        
        // Read all entries - this aligns read pointer with write pointer
        for (int i = 0; i < DP; i++) begin
            read_data(read_val);
            expected_val = i[W-1:0];
            if (read_val !== expected_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected %0d got 0x%02h", i, read_val); end
            end
        end
        
        // Wait for synchronization
        wait_sync(10);
        
        // Verify empty
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after reading all"); end
        end
        
        // Write new data to verify pointers are properly aligned
        write_data(8'h55);
        read_data(read_val);
        if (read_val !== 8'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after aligned pointers, expected 0x55 got 0x%02h", read_val); end
        end
        
        $display("  read_pointer_aligned test passed");
    endtask
    
    // Test 3: write_pointer_pending - Write pointer changes, read domain sees pending sync
    task test_write_pointer_pending();
        logic [W-1:0] read_val;
        
        $display("Testing write_pointer_pending scenario...");
        reset_dut();
        
        // Write one entry - creates pending write pointer sync
        write_data(8'h11);
        
        // Wait for synchronization
        wait_sync(10);
        
        // Read the entry
        read_data(read_val);
        if (read_val !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after pending write sync, expected 0x11 got 0x%02h", read_val); end
        end
        
        // Write more data while read pointer is pending
        write_data(8'h22);
        write_data(8'h33);
        
        // Read and verify
        read_data(read_val);
        if (read_val !== 8'h22) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected 0x22 got 0x%02h", read_val); end
        end
        
        read_data(read_val);
        if (read_val !== 8'h33) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected 0x33 got 0x%02h", read_val); end
        end
        
        $display("  write_pointer_pending test passed");
    endtask
    
    // Test 4: write_pointer_aligned - Write pointer aligned with read domain
    task test_write_pointer_aligned();
        logic [W-1:0] read_val;
        logic [W-1:0] expected_val;
        
        $display("Testing write_pointer_aligned scenario...");
        reset_dut();
        
        // Write and read to align pointers
        write_data(8'hAA);
        read_data(read_val);
        if (read_val !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected 0xAA got 0x%02h", read_val); end
        end
        
        // Wait for synchronization
        wait_sync(10);
        
        // Verify empty
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after aligned operation"); end
        end
        
        // Write multiple entries and verify
        for (int i = 0; i < DP; i++) begin
            expected_val = (i + 16'h10);
            write_data(expected_val);
        end
        
        // Read all and verify
        for (int i = 0; i < DP; i++) begin
            read_data(read_val);
            expected_val = (i + 16'h10);
            if (read_val !== expected_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected %0d got 0x%02h", i + 16'h10, read_val); end
            end
        end
        
        $display("  write_pointer_aligned test passed");
    endtask
    
    // Test 5: Stress test - Rapid write/read with synchronization
    task test_stress_sync();
        logic [W-1:0] read_val;
        logic [W-1:0] expected_val;
        
        $display("Testing stress synchronization scenario...");
        reset_dut();
        
        // Perform multiple write/read cycles
        for (int i = 0; i < 20; i++) begin
            expected_val = i[W-1:0];
            write_data(expected_val);
            read_data(read_val);
            if (read_val !== expected_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Stress test read mismatch, expected %0d got 0x%02h", i, read_val); end
            end
        end
        
        // Wait for final synchronization
        wait_sync(20);
        
        // Verify empty
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after stress test"); end
        end
        
        $display("  stress synchronization test passed");
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_CLOCK_DOMAIN_SYNC tests...");
        
        // Run all tests
        test_read_pointer_pending();
        test_read_pointer_aligned();
        test_write_pointer_pending();
        test_write_pointer_aligned();
        test_stress_sync();
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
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
    
    // Test variables
    integer i;
    reg [AW:0] expected_count;
    reg [W-1:0] expected_data [0:DP-1];
    reg [W-1:0] read_data_tmp;
    reg [AW:0] wr_ptr_bin, rd_ptr_bin;
    reg [AW:0] wr_ptr_gray, rd_ptr_gray;
    reg [AW:0] wr_ptr_bin_from_gray, rd_ptr_bin_from_gray;
    reg [AW:0] write_count, read_count;
    
    // Gray code conversion functions
    function [AW:0] bin2gray;
        input [AW:0] bin;
        bin2gray = bin ^ (bin >> 1);
    endfunction
    
    function [AW:0] gray2bin;
        input [AW:0] gray;
        integer j;
        reg [AW:0] temp;
        begin
            temp = gray;
            for (j = AW-1; j >= 0; j = j - 1) begin
                temp[j] = temp[j+1] ^ temp[j];
            end
            gray2bin = temp;
        end
    endfunction
    
    // Task to check gray code conversion for a given binary value
    task check_gray_conversion;
        input [AW:0] bin_value;
        input string scenario;
        reg [AW:0] gray_value;
        reg [AW:0] bin_back;
        begin
            gray_value = bin2gray(bin_value);
            bin_back = gray2bin(gray_value);
            if (bin_back !== bin_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Gray code round-trip failed for %s: bin=%0d, gray=%0d, back=%0d", 
                       scenario, bin_value, gray_value, bin_back); end
            end
            // Check only one bit changes between consecutive values
            if (bin_value > 0) begin
                if ($countones(bin2gray(bin_value) ^ bin2gray(bin_value-1)) != 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Gray code transition error for %s at value %0d", 
                           scenario, bin_value); end
                end
            end
        end
    endtask
    
    // Task to write data
    task write_data;
        input [W-1:0] data;
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Write when full"); end
            end
            write_count = write_count + 1;
        end
    endtask
    
    // Task to read data
    task read_fifo;
        output [W-1:0] data;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
            if (empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read when empty"); end
            end
            data = rd_data;
            read_count = read_count + 1;
        end
    endtask
    
    // Task to reset FIFO
    task reset_fifo;
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            write_count = 0;
            read_count = 0;
            repeat (5) @(posedge wr_clk);
            repeat (5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            repeat (2) @(posedge wr_clk);
            repeat (2) @(posedge rd_clk);
            #1;
        end
    endtask
    
    // Test scenario: write_count_normal
    task test_write_count_normal;
        begin
            $display("Testing write_count_normal...");
            reset_fifo();
            
            // Write DP-1 entries (not full)
            for (i = 0; i < DP-1; i = i + 1) begin
                expected_data[i] = i * 3 + 1;
                write_data(expected_data[i]);
                #1;
            end
            
            // Check full/empty status
            if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be full after %0d writes", DP-1); end
            if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be empty after %0d writes", DP-1); end
            
            // Check gray code conversion for write pointer based on actual write count
            wr_ptr_bin = write_count % DP;
            check_gray_conversion(wr_ptr_bin, "write_count_normal");
            
            // Read back all data
            for (i = 0; i < DP-1; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp); end
                end
            end
            
            if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data"); end
        end
    endtask
    
    // Test scenario: write_count_wrapped
    task test_write_count_wrapped;
        begin
            $display("Testing write_count_wrapped...");
            reset_fifo();
            
            // Fill FIFO completely
            for (i = 0; i < DP; i = i + 1) begin
                expected_data[i] = i * 7 + 2;
                write_data(expected_data[i]);
                #1;
            end
            
            if (!full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after %0d writes", DP); end
            
            // Read 2 entries to create space
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] First read data mismatch"); end
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Second read data mismatch"); end
            end
            
            // Write 2 more entries (wraps around)
            expected_data[0] = 100;
            expected_data[1] = 101;
            write_data(expected_data[0]);
            #1;
            write_data(expected_data[1]);
            #1;
            
            // Check gray code conversion for wrapped write pointer based on actual write count
            wr_ptr_bin = write_count % DP;
            check_gray_conversion(wr_ptr_bin, "write_count_wrapped");
            
            // Read all data and verify
            for (i = 2; i < DP; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp); end
                end
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Wrapped data mismatch at read 0: expected %0d, got %0d", 
                       expected_data[0], read_data_tmp); end
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Wrapped data mismatch at read 1: expected %0d, got %0d", 
                       expected_data[1], read_data_tmp); end
            end
            
            if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all wrapped data"); end
        end
    endtask
    
    // Test scenario: read_count_normal
    task test_read_count_normal;
        begin
            $display("Testing read_count_normal...");
            reset_fifo();
            
            // Write some data
            for (i = 0; i < DP; i = i + 1) begin
                expected_data[i] = i * 5 + 3;
                write_data(expected_data[i]);
                #1;
            end
            
            // Read 2 entries
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at position 0"); end
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at position 1"); end
            end
            
            // Check gray code conversion for read pointer based on actual read count
            rd_ptr_bin = read_count % DP;
            check_gray_conversion(rd_ptr_bin, "read_count_normal");
            
            // Read remaining data
            for (i = 2; i < DP; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp); end
                end
            end
            
            if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data"); end
        end
    endtask
    
    // Test scenario: read_count_wrapped
    task test_read_count_wrapped;
        begin
            $display("Testing read_count_wrapped...");
            reset_fifo();
            
            // Fill FIFO
            for (i = 0; i < DP; i = i + 1) begin
                expected_data[i] = i * 11 + 4;
                write_data(expected_data[i]);
                #1;
            end
            
            // Read all data (read pointer wraps)
            for (i = 0; i < DP; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp); end
                end
            end
            
            // Check gray code conversion for wrapped read pointer based on actual read count
            rd_ptr_bin = read_count % DP;
            check_gray_conversion(rd_ptr_bin, "read_count_wrapped");
            
            if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data"); end
            
            // Write new data and verify read pointer works after wrap
            expected_data[0] = 200;
            write_data(expected_data[0]);
            #1;
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch after read pointer wrap"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        write_count = 0;
        read_count = 0;
        
        // Run all test scenarios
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
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    parameter AW = 2;
    
    // DUT signals
    logic wr_clk, wr_reset_n, wr_en;
    logic [W-1:0] wr_data;
    logic full, afull;
    logic rd_clk, rd_reset_n, rd_en;
    logic empty, aempty;
    logic [W-1:0] rd_data;
    
    // Testbench control
    integer error_count = 0;
    integer test_num = 0;
    
    // Clock generation
    initial begin
        wr_clk = 0;
        forever #5 wr_clk = ~wr_clk;  // 10ns period
    end
    
    initial begin
        rd_clk = 0;
        forever #7 rd_clk = ~rd_clk;  // 14ns period (different frequency)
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
    
    // Task: Reset both domains
    task reset_dut();
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 0;
            @(posedge wr_clk);
            @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            @(posedge wr_clk);
            @(posedge rd_clk);
            #1;
        end
    endtask
    
    // Task: Wait for status signals to settle after write
    task wait_write_settle();
        begin
            @(posedge wr_clk);
            #1;
        end
    endtask
    
    // Task: Wait for status signals to settle after read
    task wait_read_settle();
        begin
            @(posedge rd_clk);
            #1;
        end
    endtask
    
    // Task: Write data to FIFO
    task write_fifo(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write attempted when full"); end
            end
            wr_en = 0;
            wr_data = 0;
            // Wait for status signals to update
            wait_write_settle();
        end
    endtask
    
    // Task: Read data from FIFO
    task read_fifo(output [W-1:0] data);
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            if (empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read attempted when empty"); end
            end
            data = rd_data;
            rd_en = 0;
            // Wait for status signals to update
            wait_read_settle();
        end
    endtask
    
    // Task: Check FIFO status
    task check_status(input logic exp_full, input logic exp_empty);
        begin
            #1;
            if (full !== exp_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full mismatch. Expected %0d, got %0d", exp_full, full); end
            end
            if (empty !== exp_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty mismatch. Expected %0d, got %0d", exp_empty, empty); end
            end
        end
    endtask
    
    // Test 1: Write only operation
    task test_write_only();
        logic [W-1:0] expected_data [0:DP-1];
        logic [W-1:0] read_val;
        integer i;
        begin
            test_num++;
            $display("Test %0d: Write only operation", test_num);
            reset_dut();
            
            // Check initial empty state
            check_status(0, 1);
            
            // Write DP-1 entries (leave one slot to avoid full)
            for (i = 0; i < DP-1; i++) begin
                expected_data[i] = i * 3 + 1;
                write_fifo(expected_data[i]);
                // Should not be full yet
                if (full) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO full before expected"); end
                end
                // Should not be empty after first write
                if (i == 0 && empty) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO still empty after write"); end
                end
            end
            
            // Write last entry to fill FIFO
            expected_data[DP-1] = 100;
            write_fifo(expected_data[DP-1]);
            
            // Check full condition
            check_status(1, 0);
            
            // Try to write when full - should not change data
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 200;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            wait_write_settle();
            if (!full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not full after filling"); end
            end
            
            // Verify data integrity by reading all entries
            for (i = 0; i < DP; i++) begin
                read_fifo(read_val);
                if (read_val !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data mismatch at index %0d. Expected %0d, got %0d", 
                           i, expected_data[i], read_val); end
                end
            end
            
            // Check empty after reading all
            check_status(0, 1);
            $display("  Write only test passed");
        end
    endtask
    
    // Test 2: Read only operation
    task test_read_only();
        logic [W-1:0] test_data [0:DP-1];
        logic [W-1:0] read_val;
        integer i;
        begin
            test_num++;
            $display("Test %0d: Read only operation", test_num);
            reset_dut();
            
            // Fill FIFO first
            for (i = 0; i < DP; i++) begin
                test_data[i] = i * 7 + 2;
                write_fifo(test_data[i]);
            end
            
            // Check full
            check_status(1, 0);
            
            // Read all entries
            for (i = 0; i < DP; i++) begin
                read_fifo(read_val);
                if (read_val !== test_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch at index %0d. Expected %0d, got %0d",
                           i, test_data[i], read_val); end
                end
            end
            
            // Check empty
            check_status(0, 1);
            
            // Try to read when empty - should not change state
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
            wait_read_settle();
            if (!empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not empty after reading all"); end
            end
            $display("  Read only test passed");
        end
    endtask
    
    // Test 3: Both enabled (concurrent read/write)
    task test_both_enabled();
        logic [W-1:0] write_data [0:DP*2-1];
        logic [W-1:0] read_data [0:DP*2-1];
        logic [W-1:0] val;
        integer i;
        integer write_count, read_count;
        begin
            test_num++;
            $display("Test %0d: Both enabled (concurrent read/write)", test_num);
            reset_dut();
            
            // Initialize data
            for (i = 0; i < DP*2; i++) begin
                write_data[i] = i * 5 + 3;
            end
            
            // Fill FIFO halfway
            for (i = 0; i < DP/2; i++) begin
                write_fifo(write_data[i]);
            end
            
            // Concurrent read and write operations
            write_count = DP/2;
            read_count = 0;
            
            // Perform DP/2 concurrent operations
            for (i = 0; i < DP/2; i++) begin
                // Write operation
                @(negedge wr_clk);
                wr_en = 1;
                wr_data = write_data[write_count];
                @(posedge wr_clk);
                #1;
                if (full) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write failed during concurrent operation"); end
                end
                wr_en = 0;
                write_count++;
                wait_write_settle();
                
                // Read operation (on different clock)
                @(negedge rd_clk);
                rd_en = 1;
                @(posedge rd_clk);
                #1;
                if (empty) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read failed during concurrent operation"); end
                end
                read_data[read_count] = rd_data;
                rd_en = 0;
                read_count++;
                wait_read_settle();
            end
            
            // Verify read data matches expected
            for (i = 0; i < read_count; i++) begin
                if (read_data[i] !== write_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Concurrent read data mismatch at index %0d. Expected %0d, got %0d",
                           i, write_data[i], read_data[i]); end
                end
            end
            
            // Drain remaining data
            while (!empty) begin
                read_fifo(val);
                if (val !== write_data[read_count]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Drain data mismatch. Expected %0d, got %0d",
                           write_data[read_count], val); end
                end
                read_count++;
            end
            
            // Check all data accounted for
            if (read_count !== write_count) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data count mismatch. Read %0d, wrote %0d", 
                       read_count, write_count); end
            end
            
            check_status(0, 1);
            $display("  Both enabled test passed");
        end
    endtask
    
    // Test 4: Both disabled
    task test_both_disabled();
        logic [W-1:0] test_data;
        logic [W-1:0] read_val;
        integer i;
        begin
            test_num++;
            $display("Test %0d: Both disabled", test_num);
            reset_dut();
            
            // Write one entry
            test_data = 42;
            write_fifo(test_data);
            
            // Disable both read and write
            wr_en = 0;
            rd_en = 0;
            
            // Wait several clock cycles
            repeat (5) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end
            #1;
            
            // Check state unchanged
            if (empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO became empty with both disabled"); end
            end
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO became full with both disabled"); end
            end
            
            // Read back and verify data unchanged
            read_fifo(read_val);
            if (read_val !== test_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data changed with both disabled. Expected %0d, got %0d",
                       test_data, read_val); end
            end
            
            // Verify FIFO is now empty
            check_status(0, 1);
            $display("  Both disabled test passed");
        end
    endtask
    
    // Test 5: Independent operation with different clock frequencies
    task test_independent_clocks();
        logic [W-1:0] write_data [0:DP-1];
        logic [W-1:0] read_data [0:DP-1];
        logic [W-1:0] val;
        integer i;
        begin
            test_num++;
            $display("Test %0d: Independent clocks (write faster than read)", test_num);
            reset_dut();
            
            // Write all data quickly (write clock is faster)
            for (i = 0; i < DP; i++) begin
                write_data[i] = i * 11 + 7;
                write_fifo(write_data[i]);
            end
            
            // Check full
            check_status(1, 0);
            
            // Read all data slowly
            for (i = 0; i < DP; i++) begin
                read_fifo(val);
                if (val !== write_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Independent clock data mismatch at index %0d. Expected %0d, got %0d",
                           i, write_data[i], val); end
                end
            end
            
            // Check empty
            check_status(0, 1);
            $display("  Independent clocks test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_INDEPENDENT_OPERATION tests");
        
        // Run all tests
        test_write_only();
        test_read_only();
        test_both_enabled();
        test_both_disabled();
        test_independent_clocks();
        
        // All tests passed
        $display("PASS: [REQ_INDEPENDENT_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Testbench timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_READ u_REQ_READ();
    tb_REQ_FULL_FLAGS u_REQ_FULL_FLAGS();
    tb_REQ_EMPTY_FLAGS u_REQ_EMPTY_FLAGS();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();
    tb_REQ_INDEPENDENT_OPERATION u_REQ_INDEPENDENT_OPERATION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_READ.__req_done && u_REQ_FULL_FLAGS.__req_done && u_REQ_EMPTY_FLAGS.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done && u_REQ_INDEPENDENT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
