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
        
        // Wait a few cycles
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check reset state
        if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after write reset"); end
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after write reset"); end
        if (afull !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after write reset"); end
        if (aempty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after write reset"); end
        
        // Try writing while in reset
        wr_en = 1;
        wr_data = 8'hAA;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Check still empty after write attempt during reset
        @(posedge rd_clk);
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] write occurred during write reset"); end
        
        // Test 2: Read reset only
        $display("Test 2: Read reset only");
        wr_reset_n = 1;
        rd_reset_n = 0;
        
        // Wait a few cycles
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check reset state
        if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after read reset"); end
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after read reset"); end
        if (afull !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after read reset"); end
        if (aempty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after read reset"); end
        
        // Try reading while in reset
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        // Check still empty after read attempt during reset
        @(posedge rd_clk);
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read occurred during read reset"); end
        
        // Test 3: Both resets released
        $display("Test 3: Both resets released");
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        // Wait for synchronization
        repeat (10) @(posedge wr_clk);
        repeat (10) @(posedge rd_clk);
        
        // Check initial state after reset release
        if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after reset release"); end
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after reset release"); end
        if (afull !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after reset release"); end
        if (aempty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after reset release"); end
        
        // Write one entry
        wr_en = 1;
        wr_data = 8'h55;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Wait for synchronization
        repeat (5) @(posedge rd_clk);
        
        // Check FIFO is not empty after write
        if (empty !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO still empty after write post-reset"); end
        
        // Read the entry
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        // Check data
        if (rd_data !== 8'h55) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Read data mismatch after reset release"); end
        
        // Wait for synchronization
        repeat (5) @(posedge wr_clk);
        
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
        repeat (5) @(posedge rd_clk);
        
        // Check FIFO has data
        if (empty !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO empty after writes"); end
        
        // Assert write reset
        wr_reset_n = 0;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check reset state
        if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after write reset during operation"); end
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after write reset during operation"); end
        
        // Release write reset
        wr_reset_n = 1;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check FIFO is empty after reset
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after write reset during operation"); end
        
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
        repeat (5) @(posedge rd_clk);
        
        // Assert read reset
        rd_reset_n = 0;
        repeat (5) @(posedge rd_clk);
        repeat (5) @(posedge wr_clk);
        
        // Check reset state
        if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after read reset during operation"); end
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after read reset during operation"); end
        
        // Release read reset
        rd_reset_n = 1;
        repeat (5) @(posedge rd_clk);
        repeat (5) @(posedge wr_clk);
        
        // Check FIFO is empty after read reset
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after read reset during operation"); end
        
        // Test 6: Both resets asserted simultaneously
        $display("Test 6: Both resets asserted simultaneously");
        wr_reset_n = 0;
        rd_reset_n = 0;
        
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check reset state
        if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after both resets"); end
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after both resets"); end
        if (afull !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after both resets"); end
        if (aempty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after both resets"); end
        
        // Release both resets
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        repeat (10) @(posedge wr_clk);
        repeat (10) @(posedge rd_clk);
        
        // Verify normal operation works after both resets
        wr_en = 1;
        wr_data = 8'h77;
        @(posedge wr_clk);
        wr_en = 0;
        
        repeat (5) @(posedge rd_clk);
        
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

// ===== Requirement Group: REQ_WRITE =====
module tb_REQ_WRITE;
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
    logic [AW:0] expected_wr_ptr = 0;
    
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
    
    // Task to perform reset
    task do_reset();
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        write_count = 0;
        read_count = 0;
        expected_wr_ptr = 0;
    endtask
    
    // Task to perform a write operation
    task do_write(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        #1;
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write attempted when full"); end
        end
        // Store expected data
        expected_data[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        write_count++;
        @(negedge wr_clk);
        wr_en = 0;
    endtask
    
    // Task to check write pointer advancement
    task check_write_pointer(input [AW:0] expected_ptr, input string scenario);
        logic [AW:0] actual_ptr;
        // Read the write pointer indirectly through full/empty behavior
        // Since we can't directly access internal signals, verify through FIFO behavior
        if (write_count >= DP) begin
            if (!full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after %0d writes (%s)", write_count, scenario); end
            end
        end
    endtask
    
    // Test 1: Write zero value
    task test_write_zero();
        logic [W-1:0] test_data = 8'h00;
        $display("Testing write_zero...");
        do_write(test_data);
        // Verify write happened by reading back
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        if (rd_data !== test_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_zero: Expected %h, got %h", test_data, rd_data); end
        end
        rd_en = 0;
        read_count++;
        @(negedge rd_clk);
    endtask
    
    // Test 2: Write non-zero value
    task test_write_nonzero();
        logic [W-1:0] test_data = 8'hA5;
        $display("Testing write_nonzero...");
        do_write(test_data);
        // Verify write happened by reading back
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        if (rd_data !== test_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_nonzero: Expected %h, got %h", test_data, rd_data); end
        end
        rd_en = 0;
        read_count++;
        @(negedge rd_clk);
    endtask
    
    // Test 3: Write disabled - pointer should not advance
    task test_write_disabled();
        logic [W-1:0] test_data = 8'h3C;
        logic [W-1:0] read_back;
        $display("Testing write_disabled...");
        
        // First, write a known value
        do_write(test_data);
        
        // Now try to write with wr_en low
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 8'hFF; // Different data that should NOT be written
        @(posedge wr_clk);
        #1;
        @(negedge wr_clk);
        
        // Read back - should still get the original data
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        read_back = rd_data;
        rd_en = 0;
        @(negedge rd_clk);
        
        if (read_back !== test_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_disabled: Data changed when write disabled. Expected %h, got %h", test_data, read_back); end
        end
        read_count++;
    endtask
    
    // Test 4: Write to last address
    task test_write_last_address();
        logic [W-1:0] test_data;
        $display("Testing write_last_address...");
        
        // Fill FIFO to last address
        for (int i = 0; i < DP; i++) begin
            test_data = i[W-1:0];
            do_write(test_data);
        end
        
        // Check FIFO is full
        #1;
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should be full after writing all locations"); end
        end
        
        // Try to write when full - should be ignored
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hDE;
        @(posedge wr_clk);
        #1;
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should remain full after write attempt"); end
        end
        @(negedge wr_clk);
        wr_en = 0;
        
        // Read back all data to verify correct values were stored
        for (int i = 0; i < DP; i++) begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            if (rd_data !== expected_data[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_last_address: Data mismatch at position %0d. Expected %h, got %h", 
                       i, expected_data[i], rd_data); end
            end
            rd_en = 0;
            read_count++;
            @(negedge rd_clk);
        end
        
        // Verify FIFO is now empty
        #1;
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should be empty after reading all data"); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        do_reset();
        
        // Run tests
        test_write_zero();
        test_write_nonzero();
        test_write_disabled();
        test_write_last_address();
        
        // All tests passed
        $display("PASS: [REQ_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Test timeout"); end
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
   
   // Task to write data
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
         mem_model[expected_count[AW-1:0]] = data;
         expected_count = expected_count + 1;
         wr_en = 0;
         wr_data = 0;
      end
   endtask
   
   // Task to read data and check
   task read_fifo;
      input [W-1:0] expected;
      begin
         @(negedge rd_clk);
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read attempted when empty"); end
         end
         if (rd_data !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %0d, got %0d", expected, rd_data); end
         end
         expected_count = expected_count - 1;
         rd_en = 0;
      end
   endtask
   
   // Task to check empty state
   task check_empty;
      begin
         @(negedge rd_clk);
         #1;
         if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be empty"); end
         end
      end
   endtask
   
   // Task to check non-empty state
   task check_not_empty;
      begin
         @(negedge rd_clk);
         #1;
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
    integer errors = 0;
    integer writes_done = 0;
    integer reads_done = 0;
    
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
        // Reset and initialize
        reset_dut();
        
        // Check initial state after reset
        check_flags(0, 0, "after_reset");
        
        // Test 1: Fill FIFO to almost full (3 entries for DP=4)
        $display("Test 1: Fill to almost full");
        for (int i = 0; i < DP-1; i++) begin
            write_data(i);
            #1;
            // After writing DP-1 entries, should be almost full but not full
            if (i < DP-2) begin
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
        // After reading 2 from full (2 entries left), should not be almost full
        check_flags(0, 0, "after_second_read");
        
        // Test 6: Fill back to almost full
        $display("Test 6: Refill to almost full");
        write_data(10);
        #1;
        check_flags(0, 0, "after_write_1_of_2");
        write_data(11);
        #1;
        check_flags(0, 1, "after_write_2_of_2");
        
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
        write_data(31);
        #1;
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
        for (int i = 0; i < DP-1; i++) begin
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
    
    // Initial reset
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
    end
    
    // Main test sequence
    initial begin
        // Wait for reset to complete
        @(posedge wr_reset_n);
        @(posedge rd_reset_n);
        #10;
        
        // Test 1: empty_asserted - After reset, FIFO should be empty
        check_empty(1, "empty should be asserted after reset");
        check_aempty(1, "aempty should be asserted after reset");
        
        // Test 2: empty_deasserted - Write one data, empty should deassert
        write_data(8'hAA);
        #10;
        check_empty(0, "empty should deassert after first write");
        check_aempty(1, "aempty should still be asserted with 1 entry");
        
        // Test 3: almost_empty - Write one more, aempty should deassert
        write_data(8'hBB);
        #10;
        check_empty(0, "empty should remain deasserted");
        check_aempty(0, "aempty should deassert with 2 entries");
        
        // Test 4: Read one data, aempty should assert again
        read_data();
        #10;
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        // Test 5: Read last data, empty should assert
        read_data();
        #10;
        check_empty(1, "empty should assert after reading last entry");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 6: Write and read simultaneously to verify flags update correctly
        // Write 2 entries
        write_data(8'h11);
        write_data(8'h22);
        #10;
        check_empty(0, "empty should deassert after writes");
        check_aempty(0, "aempty should deassert with 2 entries");
        
        // Read 1 entry
        read_data();
        #10;
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        // Read last entry
        read_data();
        #10;
        check_empty(1, "empty should assert after reading all entries");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 7: Fill FIFO to verify empty stays deasserted
        for (int i = 0; i < DP; i++) begin
            write_data(i);
        end
        #10;
        check_empty(0, "empty should deassert when FIFO has entries");
        check_aempty(0, "aempty should deassert when FIFO has 4 entries");
        
        // Test 8: Read all entries, verify empty asserts at end
        for (int i = 0; i < DP; i++) begin
            read_data();
            #5;
        end
        #10;
        check_empty(1, "empty should assert after reading all entries");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 9: Verify flags with alternating write/read
        write_data(8'h33);
        #5;
        read_data();
        #10;
        check_empty(1, "empty should assert after write then read");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 10: Write multiple, read one, verify aempty behavior
        write_data(8'h44);
        write_data(8'h55);
        write_data(8'h66);
        #10;
        check_empty(0, "empty should deassert with 3 entries");
        check_aempty(0, "aempty should deassert with 3 entries");
        
        read_data();
        #10;
        check_empty(0, "empty should remain deasserted with 2 entries");
        check_aempty(0, "aempty should remain deasserted with 2 entries");
        
        read_data();
        #10;
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        read_data();
        #10;
        check_empty(1, "empty should assert with 0 entries");
        check_aempty(1, "aempty should assert with 0 entries");
        
        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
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
    endtask
    
    // Task to read data
    task read_data();
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
    endtask
    
    // Task to wait for synchronization
    task wait_sync(input integer cycles);
        repeat (cycles) @(posedge wr_clk);
        repeat (cycles) @(posedge rd_clk);
    endtask
    
    // Test 1: read_pointer_pending - Read pointer changes, write domain sees pending sync
    task test_read_pointer_pending();
        logic [W-1:0] expected_data;
        
        $display("Testing read_pointer_pending scenario...");
        reset_dut();
        
        // Fill FIFO with 2 entries
        write_data(8'hAA);
        write_data(8'hBB);
        
        // Read one entry - this creates a pending read pointer sync
        read_data();
        
        // Wait for synchronization to propagate
        wait_sync(10);
        
        // Verify we can still write (FIFO not full)
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO incorrectly full after read"); end
        end
        
        // Write more data to verify write pointer still works
        write_data(8'hCC);
        
        // Read remaining data and verify
        read_data();
        if (rd_data !== 8'hBB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after pending read sync, expected 0xBB got 0x%02h", rd_data); end
        end
        
        read_data();
        if (rd_data !== 8'hCC) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after pending read sync, expected 0xCC got 0x%02h", rd_data); end
        end
        
        $display("  read_pointer_pending test passed");
    endtask
    
    // Test 2: read_pointer_aligned - Read pointer aligned with write domain
    task test_read_pointer_aligned();
        logic [W-1:0] expected_data;
        
        $display("Testing read_pointer_aligned scenario...");
        reset_dut();
        
        // Fill FIFO completely
        for (int i = 0; i < DP; i++) begin
            write_data(i);
        end
        
        // Verify full
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not full after filling"); end
        end
        
        // Read all entries - this aligns read pointer with write pointer
        for (int i = 0; i < DP; i++) begin
            read_data();
            if (rd_data !== i) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected %0d got 0x%02h", i, rd_data); end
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
        read_data();
        if (rd_data !== 8'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after aligned pointers, expected 0x55 got 0x%02h", rd_data); end
        end
        
        $display("  read_pointer_aligned test passed");
    endtask
    
    // Test 3: write_pointer_pending - Write pointer changes, read domain sees pending sync
    task test_write_pointer_pending();
        logic [W-1:0] expected_data;
        
        $display("Testing write_pointer_pending scenario...");
        reset_dut();
        
        // Write one entry - creates pending write pointer sync
        write_data(8'h11);
        
        // Wait for synchronization
        wait_sync(10);
        
        // Read the entry
        read_data();
        if (rd_data !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after pending write sync, expected 0x11 got 0x%02h", rd_data); end
        end
        
        // Write more data while read pointer is pending
        write_data(8'h22);
        write_data(8'h33);
        
        // Read and verify
        read_data();
        if (rd_data !== 8'h22) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected 0x22 got 0x%02h", rd_data); end
        end
        
        read_data();
        if (rd_data !== 8'h33) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected 0x33 got 0x%02h", rd_data); end
        end
        
        $display("  write_pointer_pending test passed");
    endtask
    
    // Test 4: write_pointer_aligned - Write pointer aligned with read domain
    task test_write_pointer_aligned();
        logic [W-1:0] expected_data;
        
        $display("Testing write_pointer_aligned scenario...");
        reset_dut();
        
        // Write and read to align pointers
        write_data(8'hAA);
        read_data();
        if (rd_data !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected 0xAA got 0x%02h", rd_data); end
        end
        
        // Wait for synchronization
        wait_sync(10);
        
        // Verify empty
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after aligned operation"); end
        end
        
        // Write multiple entries and verify
        for (int i = 0; i < DP; i++) begin
            write_data(i + 16'h10);
        end
        
        // Read all and verify
        for (int i = 0; i < DP; i++) begin
            read_data();
            if (rd_data !== (i + 16'h10)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected %0d got 0x%02h", i + 16'h10, rd_data); end
            end
        end
        
        $display("  write_pointer_aligned test passed");
    endtask
    
    // Test 5: Stress test - Rapid write/read with synchronization
    task test_stress_sync();
        logic [W-1:0] expected_data;
        
        $display("Testing stress synchronization scenario...");
        reset_dut();
        
        // Perform multiple write/read cycles
        for (int i = 0; i < 20; i++) begin
            write_data(i);
            read_data();
            if (rd_data !== i) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Stress test read mismatch, expected %0d got 0x%02h", i, rd_data); end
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

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WRITE u_REQ_WRITE();
    tb_REQ_READ u_REQ_READ();
    tb_REQ_FULL_FLAGS u_REQ_FULL_FLAGS();
    tb_REQ_EMPTY_FLAGS u_REQ_EMPTY_FLAGS();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE.__req_done && u_REQ_READ.__req_done && u_REQ_FULL_FLAGS.__req_done && u_REQ_EMPTY_FLAGS.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
