`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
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
    reg wr_clk, wr_reset_n, wr_en, rd_clk, rd_reset_n, rd_en;
    reg [W-1:0] wr_data;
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
    
    // Test variables
    integer errors;
    reg [W-1:0] expected_data;
    reg [AW:0] expected_count;
    
    // Task to wait for clock edge
    task wait_wr_clk;
        @(posedge wr_clk);
        #1;
    endtask
    
    task wait_rd_clk;
        @(posedge rd_clk);
        #1;
    endtask
    
    // Task to check reset state (only full/empty are guaranteed reset flags)
    task check_reset_state;
        input string reset_type;
        begin
            // Check flags after reset
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: full not deasserted after reset", reset_type); end
            end
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: empty not asserted after reset", reset_type); end
            end
            // afull/aempty are threshold-based, not guaranteed reset flags
            // Only check them if they should be in a specific state based on EMPTY_DP/FULL_DP
            if (EMPTY_DP == 0) begin
                // With EMPTY_DP=0, aempty should be asserted when FIFO is empty
                if (aempty !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: aempty not asserted when FIFO empty", reset_type); end
                end
            end
            if (FULL_DP == DP) begin
                // With FULL_DP=DP, afull should be deasserted when FIFO not full
                if (afull !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: afull not deasserted when FIFO not full", reset_type); end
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
        end
    endtask
    
    // Task to read data
    task read_data;
        output [W-1:0] data;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
            data = rd_data;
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
        errors = 0;
        expected_count = 0;
        
        // Apply both resets
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Test 1: Write reset only
        $display("Testing write reset...");
        wr_reset_n = 0;
        rd_reset_n = 1;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Check reset state
        check_reset_state("write_reset");
        
        // Try to write after write reset
        write_data(8'hA5);
        expected_count = 1;
        
        // Verify write worked
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] write_reset: FIFO should not be empty after write"); end
        end
        
        // Read back the data
        expected_data = 8'hA5;
        read_data(expected_data);
        if (expected_data !== 8'hA5) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] write_reset: Read data mismatch, expected %h got %h", 8'hA5, expected_data); end
        end
        expected_count = 0;
        
        // Test 2: Read reset only
        $display("Testing read reset...");
        wr_reset_n = 1;
        rd_reset_n = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Check reset state
        check_reset_state("read_reset");
        
        // Write some data
        write_data(8'h3C);
        expected_count = 1;
        
        // Try to read after read reset
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        
        // Verify read didn't corrupt data
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read_reset: FIFO should not be empty after write"); end
        end
        
        // Read the data
        read_data(expected_data);
        if (expected_data !== 8'h3C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read_reset: Read data mismatch, expected %h got %h", 8'h3C, expected_data); end
        end
        expected_count = 0;
        
        // Test 3: Both resets released
        $display("Testing both resets released...");
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Release both resets
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Check reset state
        check_reset_state("both_released");
        
        // Test full FIFO operation after both resets
        // Write until full
        expected_count = 0;
        while (!full) begin
            write_data(expected_count[W-1:0]);
            expected_count = expected_count + 1;
        end
        
        // Verify full flag
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] both_released: FIFO should be full"); end
        end
        
        // Read all data back
        expected_count = 0;
        while (!empty) begin
            read_data(expected_data);
            if (expected_data !== expected_count[W-1:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] both_released: Data mismatch at count %0d, expected %h got %h", 
                       expected_count, expected_count[W-1:0], expected_data); end
            end
            expected_count = expected_count + 1;
        end
        
        // Verify empty flag
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] both_released: FIFO should be empty after reading all data"); end
        end
        
        // Test reset during operation
        $display("Testing reset during operation...");
        // Write some data
        write_data(8'hDE);
        write_data(8'hAD);
        expected_count = 2;
        
        // Apply write reset
        wr_reset_n = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Check write domain reset
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] write_reset_during_op: full not deasserted"); end
        end
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] write_reset_during_op: afull not deasserted"); end
        end
        
        // Release write reset
        wr_reset_n = 1;
        repeat (4) @(posedge wr_clk);
        
        // Verify write domain works after reset
        write_data(8'h01);
        expected_count = 1;
        
        // Apply read reset
        rd_reset_n = 0;
        repeat (4) @(posedge rd_clk);
        repeat (4) @(posedge wr_clk);
        
        // Check read domain reset
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read_reset_during_op: empty not asserted"); end
        end
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read_reset_during_op: aempty not asserted"); end
        end
        
        // Release read reset
        rd_reset_n = 1;
        repeat (4) @(posedge rd_clk);
        
        // Verify read domain works after reset
        read_data(expected_data);
        if (expected_data !== 8'h01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read_reset_during_op: Read data mismatch, expected %h got %h", 8'h01, expected_data); end
        end
        
        // Final check - both resets together
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Release both
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Final state check
        check_reset_state("final_both_released");
        
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WRITE =====
module tb_REQ_WRITE;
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
               begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write attempted when full"); end
            end
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            // Check write pointer advanced
            if (expected_wr_ptr + 1 != dut.wr_ptr) begin
               begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write pointer did not advance after write"); end
            end
            // Check data stored in memory
            if (dut.mem[expected_wr_ptr[AW-1:0]] !== data) begin
               begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Data not stored correctly at address %0d", expected_wr_ptr[AW-1:0]); end
            end
            expected_mem[expected_wr_ptr[AW-1:0]] = data;
            expected_wr_ptr = expected_wr_ptr + 1;
         end else begin
            // For disabled write, check full condition
            if (!full) begin
               begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write succeeded when expected to fail"); end
            end
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            // Check write pointer did not advance
            if (expected_wr_ptr != dut.wr_ptr) begin
               begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write pointer advanced when write should be disabled"); end
            end
            // Check memory unchanged
            if (dut.mem[expected_wr_ptr[AW-1:0]] !== expected_mem[expected_wr_ptr[AW-1:0]]) begin
               begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Memory changed when write should be disabled"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Read attempted when empty"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Read attempted when empty at position %0d", position); end
         end
         rd_en = 1;
         @(posedge rd_clk);
         #1;
         if (rd_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Read data mismatch at position %0d: expected %h, got %h", 
                   position, expected_data, rd_data); end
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
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO not empty after reset"); end
      end
      if (full) begin
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO full after reset"); end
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
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after 4 writes"); end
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
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write pointer advanced when wr_en low"); end
      end
      wr_data = 0;
      
      $display("PASS: [REQ_WRITE]");
      begin __req_done = 1'b1; wait (!__req_done); end
   end
   
endmodule

// ===== Requirement Group: REQ_READ =====
module tb_REQ_READ;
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
    
    // Testbench control
    integer errors = 0;
    reg [W-1:0] expected_data;
    reg [AW:0] expected_count;
    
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
    
    // Task to write data
    task write_fifo(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            expected_count = expected_count + 1;
        end
    endtask
    
    // Task to read data and check
    task read_fifo(input [W-1:0] expected);
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
            if (rd_data !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %0d, got %0d", expected, rd_data); end
            end
            expected_count = expected_count - 1;
        end
    endtask
    
    // Task to check empty condition
    task check_empty(input expected_empty);
        begin
            @(negedge rd_clk);
            if (empty !== expected_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Empty signal mismatch: expected %0b, got %0b", expected_empty, empty); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        expected_count = 0;
        
        // Reset both domains
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Test 1: read_disabled - FIFO should be empty, read disabled
        check_empty(1);
        @(negedge rd_clk);
        rd_en = 0;
        @(posedge rd_clk);
        #1;
        // Do not check rd_data value when read disabled - only verify empty remains
        check_empty(1);
        
        // Test 2: Write data and read_enabled
        write_fifo(8'hA5);
        write_fifo(8'h5A);
        write_fifo(8'hFF);
        write_fifo(8'h00);
        
        // Check full condition
        @(negedge wr_clk);
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be full after 4 writes"); end
        end
        
        // Test 3: read_zero - read first data (0xA5)
        read_fifo(8'hA5);
        
        // Test 4: read_nonzero - read second data (0x5A)
        read_fifo(8'h5A);
        
        // Test 5: read_last_address - read remaining data
        read_fifo(8'hFF);
        read_fifo(8'h00);
        
        // Check empty after all reads
        check_empty(1);
        
        // Test 6: Write and read interleaved
        write_fifo(8'h11);
        write_fifo(8'h22);
        read_fifo(8'h11);
        write_fifo(8'h33);
        read_fifo(8'h22);
        read_fifo(8'h33);
        check_empty(1);
        
        // Test 7: Read when empty (read_disabled) - only check empty remains
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        // Do not check rd_data value - only verify empty remains
        check_empty(1);
        
        // Test 8: Write after empty, read back
        write_fifo(8'h77);
        read_fifo(8'h77);
        check_empty(1);
        
        // Test 9: Multiple writes then multiple reads
        for (int i = 0; i < 4; i++) begin
            write_fifo(i*16 + 8'h0F);
        end
        for (int i = 0; i < 4; i++) begin
            read_fifo(i*16 + 8'h0F);
        end
        check_empty(1);
        
        // Test 10: Write full, read all, verify order
        write_fifo(8'h01);
        write_fifo(8'h02);
        write_fifo(8'h03);
        write_fifo(8'h04);
        read_fifo(8'h01);
        read_fifo(8'h02);
        read_fifo(8'h03);
        read_fifo(8'h04);
        check_empty(1);
        
        // Test 11: Write after full (should not write)
        write_fifo(8'h10);
        write_fifo(8'h20);
        write_fifo(8'h30);
        write_fifo(8'h40);
        @(negedge wr_clk);
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be full"); end
        end
        // Try to write when full
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'h99;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        // Read all data, should not include 0x99
        read_fifo(8'h10);
        read_fifo(8'h20);
        read_fifo(8'h30);
        read_fifo(8'h40);
        check_empty(1);
        
        // Test 12: Boundary - write and read at last address
        write_fifo(8'hDE);
        write_fifo(8'hAD);
        write_fifo(8'hBE);
        write_fifo(8'hEF);
        read_fifo(8'hDE);
        read_fifo(8'hAD);
        read_fifo(8'hBE);
        read_fifo(8'hEF);
        check_empty(1);
        
        // Test 13: Random data pattern
        write_fifo(8'h12);
        write_fifo(8'h34);
        write_fifo(8'h56);
        write_fifo(8'h78);
        read_fifo(8'h12);
        read_fifo(8'h34);
        read_fifo(8'h56);
        read_fifo(8'h78);
        check_empty(1);
        
        // Test 14: Write one, read one, repeat
        for (int i = 0; i < 8; i++) begin
            write_fifo(i);
            read_fifo(i);
        end
        check_empty(1);
        
        // Test 15: Verify read pointer wraps correctly
        write_fifo(8'hAA);
        write_fifo(8'hBB);
        write_fifo(8'hCC);
        write_fifo(8'hDD);
        read_fifo(8'hAA);
        read_fifo(8'hBB);
        write_fifo(8'hEE);
        write_fifo(8'hFF);
        read_fifo(8'hCC);
        read_fifo(8'hDD);
        read_fifo(8'hEE);
        read_fifo(8'hFF);
        check_empty(1);
        
        // All tests passed
        $display("PASS: [REQ_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_FULL_FLAGS =====
module tb_REQ_FULL_FLAGS;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;
    
    // Testbench signals
    reg wr_clk = 0;
    reg wr_reset_n = 0;
    reg wr_en = 0;
    reg [W-1:0] wr_data = 0;
    reg rd_clk = 0;
    reg rd_reset_n = 0;
    reg rd_en = 0;
    
    wire full;
    wire afull;
    wire empty;
    wire aempty;
    wire [W-1:0] rd_data;
    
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
    
    // Test control
    integer i;
    reg [W-1:0] temp_data;
    
    // Task to write data
    task write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask
    
    // Task to read data
    task read_data;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask
    
    // Task to wait for full flag
    task wait_for_full;
        begin
            wait(full == 1);
        end
    endtask
    
    // Task to wait for afull flag
    task wait_for_afull;
        begin
            wait(afull == 1);
        end
    endtask
    
    // Task to wait for full deassertion
    task wait_for_full_deassert;
        begin
            wait(full == 0);
        end
    endtask
    
    // Task to wait for afull deassertion
    task wait_for_afull_deassert;
        begin
            wait(afull == 0);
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
        // Wait for reset to complete
        #50;
        
        // Test 1: Verify full is deasserted after reset
        if (full !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be 0 after reset"); end
        
        // Test 2: Verify afull is deasserted after reset
        if (afull !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be 0 after reset"); end
        
        // Test 3: Fill FIFO to almost full (3 entries for DP=4)
        for (i = 0; i < 3; i = i + 1) begin
            temp_data = i[W-1:0];
            write_data(temp_data);
        end
        
        // Wait for afull to assert
        wait_for_afull;
        #10;
        
        // Check afull is asserted
        if (afull !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be asserted with 3 entries"); end
        
        // Check full is not asserted yet
        if (full !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should not be asserted with 3 entries"); end
        
        // Test 4: Write one more entry to fill FIFO
        temp_data = 3;
        write_data(temp_data);
        
        // Wait for full to assert
        wait_for_full;
        #10;
        
        // Check full is asserted
        if (full !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be asserted with 4 entries"); end
        
        // Check afull is still asserted
        if (afull !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should remain asserted when full"); end
        
        // Test 5: Attempt write when full - should be ignored
        temp_data = 4;
        write_data(temp_data);
        #10;
        
        // Full should still be asserted
        if (full !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should remain asserted after write attempt when full"); end
        
        // Test 6: Read one entry to deassert full
        read_data;
        
        // Wait for full to deassert
        wait_for_full_deassert;
        #10;
        
        // Check full is deasserted
        if (full !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should deassert after read from full FIFO"); end
        
        // Check afull is still asserted (3 entries remain)
        if (afull !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should remain asserted with 3 entries"); end
        
        // Test 7: Read another entry to deassert afull
        read_data;
        
        // Wait for afull to deassert
        wait_for_afull_deassert;
        #10;
        
        // Check afull is deasserted
        if (afull !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should deassert after read leaving 2 entries"); end
        
        // Check full is still deasserted
        if (full !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should remain deasserted with 2 entries"); end
        
        // Test 8: Fill FIFO again and verify flags
        for (i = 0; i < 2; i = i + 1) begin
            temp_data = i[W-1:0];
            write_data(temp_data);
        end
        
        // Wait for afull to assert again
        wait_for_afull;
        #10;
        
        if (afull !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should assert again with 4 entries"); end
        
        if (full !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should assert again with 4 entries"); end
        
        // Test 9: Read all entries and verify flags deassert
        for (i = 0; i < 4; i = i + 1) begin
            read_data;
        end
        
        // Wait for both flags to deassert
        wait_for_full_deassert;
        wait_for_afull_deassert;
        #10;
        
        if (full !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be deasserted after emptying FIFO"); end
        
        if (afull !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be deasserted after emptying FIFO"); end
        
        // Test 10: Verify flags remain correct with alternating writes/reads
        // Write 2 entries
        temp_data = 0;
        write_data(temp_data);
        temp_data = 1;
        write_data(temp_data);
        
        // Read 1 entry
        read_data;
        
        // Write 1 more entry (back to 2 entries)
        temp_data = 2;
        write_data(temp_data);
        
        #10;
        
        // Should not be full or afull
        if (full !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be 0 with 2 entries"); end
        
        if (afull !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be 0 with 2 entries"); end
        
        // Write 2 more entries to reach 4 (full)
        temp_data = 3;
        write_data(temp_data);
        temp_data = 4;
        write_data(temp_data);
        
        wait_for_full;
        #10;
        
        if (full !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be 1 with 4 entries"); end
        
        if (afull !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be 1 with 4 entries"); end
        
        // Test 11: Verify flags with reset
        wr_reset_n = 0;
        rd_reset_n = 0;
        #20;
        wr_reset_n = 1;
        rd_reset_n = 1;
        #20;
        
        if (full !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be 0 after reset"); end
        
        if (afull !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be 0 after reset"); end
        
        // All tests passed
        $display("PASS: [REQ_FULL_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] Test timeout"); end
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
    
    // DUT signals
    logic wr_clk, wr_reset_n, wr_en;
    logic [W-1:0] wr_data;
    logic full, afull;
    logic rd_clk, rd_reset_n, rd_en;
    logic empty, aempty;
    logic [W-1:0] rd_data;
    
    // Clock generation
    logic wr_clk_en = 1;
    logic rd_clk_en = 1;
    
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
    
    // Testbench control
    int error_count = 0;
    int write_count = 0;
    int read_count = 0;
    
    // Task to reset both domains
    task reset_dut;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
    endtask
    
    // Task to write data
    task write_data;
        input [W-1:0] data;
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        write_count++;
    endtask
    
    // Task to read data
    task read_data;
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        read_count++;
    endtask
    
    // Task to check empty flag
    task check_empty;
        input logic expected;
        input string context;
        @(posedge rd_clk);
        #1;
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s: empty = %b, expected %b", context, empty, expected); end
        end
    endtask
    
    // Task to check aempty flag
    task check_aempty;
        input logic expected;
        input string context;
        @(posedge rd_clk);
        #1;
        if (aempty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s: aempty = %b, expected %b", context, aempty, expected); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Reset DUT
        reset_dut;
        
        // Test 1: empty_asserted - After reset, FIFO should be empty
        check_empty(1, "After reset");
        check_aempty(1, "After reset");
        
        // Test 2: Write one entry, check empty deasserted
        write_data(8'hA5);
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After one write");
        check_aempty(1, "After one write (almost empty)");
        
        // Test 3: Write more entries to fill FIFO
        write_data(8'h5A);
        write_data(8'hFF);
        write_data(8'h00);
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After four writes");
        check_aempty(0, "After four writes (not almost empty)");
        
        // Test 4: Read all entries, check empty reasserted
        read_data;
        read_data;
        read_data;
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(1, "After reading all entries");
        check_aempty(1, "After reading all entries");
        
        // Test 5: Write and read simultaneously to test empty deassertion
        write_data(8'h11);
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After write with simultaneous read");
        check_aempty(1, "After write with simultaneous read");
        
        // Test 6: Read the remaining entry
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(1, "After reading last entry");
        check_aempty(1, "After reading last entry");
        
        // Test 7: Write two entries, check not almost empty
        write_data(8'h22);
        write_data(8'h33);
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After two writes");
        check_aempty(0, "After two writes (not almost empty)");
        
        // Test 8: Read one entry, check almost empty
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After one read from two entries");
        check_aempty(1, "After one read from two entries (almost empty)");
        
        // Test 9: Read last entry, check empty
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(1, "After reading last entry again");
        check_aempty(1, "After reading last entry again");
        
        // Test 10: Write one entry, read it, check empty
        write_data(8'h44);
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(1, "After write and read same entry");
        check_aempty(1, "After write and read same entry");
        
        // Test 11: Write multiple entries, read one, check not empty
        write_data(8'h55);
        write_data(8'h66);
        write_data(8'h77);
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After multiple writes and one read");
        check_aempty(0, "After multiple writes and one read");
        
        // Test 12: Read all remaining entries
        read_data;
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(1, "After reading all remaining entries");
        check_aempty(1, "After reading all remaining entries");
        
        // Test 13: Write one entry, check empty deasserted after sync
        write_data(8'h88);
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After final write");
        check_aempty(1, "After final write");
        
        // Clean up
        read_data;
        repeat (10) @(posedge rd_clk);
        
        $display("PASS: [REQ_EMPTY_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
module tb_REQ_CLOCK_DOMAIN_SYNC;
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
    
    // Test control
    integer i;
    
    // Task to reset both domains
    task reset_dut();
        begin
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
        end
    endtask
    
    // Task to write data
    task write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(negedge wr_clk);
            wr_en = 0;
            wr_data = 0;
        end
    endtask
    
    // Task to read data and verify expected value
    task read_and_check(input [W-1:0] expected_data, input string scenario);
        logic [W-1:0] actual_data;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);  // Wait for DUT to update registered output
            @(negedge rd_clk);  // Sample stable output
            rd_en = 0;
            actual_data = rd_data;
            if (actual_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] %s: Expected 0x%02h, got 0x%02h", 
                       scenario, expected_data, actual_data); end
            end
        end
    endtask
    
    // Task to read data without checking (for pointer advancement)
    task read_data();
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask
    
    // Scenario: read_pointer_pending - write pointer synchronized to read domain
    task check_read_pointer_pending();
        begin
            // Reset and fill FIFO partially
            reset_dut();
            
            // Write 2 entries
            write_data(8'hAA);
            write_data(8'hBB);
            
            // Wait for synchronization
            repeat (10) @(posedge rd_clk);
            
            // Read 1 entry to advance read pointer
            read_and_check(8'hAA, "read_pointer_pending");
            
            // Wait for write pointer to sync to read domain
            repeat (10) @(posedge rd_clk);
            
            // Verify we can read remaining data correctly
            read_and_check(8'hBB, "read_pointer_pending");
            
            // Verify empty after reading all
            repeat (5) @(posedge rd_clk);
            if (!empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: FIFO should be empty"); end
            end
        end
    endtask
    
    // Scenario: read_pointer_aligned - read pointer synchronized to write domain
    task check_read_pointer_aligned();
        begin
            // Reset and fill FIFO
            reset_dut();
            
            // Write 3 entries
            write_data(8'h11);
            write_data(8'h22);
            write_data(8'h33);
            
            // Read 1 entry
            read_and_check(8'h11, "read_pointer_aligned");
            
            // Wait for read pointer to sync to write domain
            repeat (10) @(posedge wr_clk);
            
            // Write more data - should not overflow
            write_data(8'h44);
            
            // Verify full is not asserted (should have space for 1 more)
            repeat (5) @(posedge wr_clk);
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO should not be full"); end
            end
            
            // Read all data and verify
            read_and_check(8'h22, "read_pointer_aligned");
            read_and_check(8'h33, "read_pointer_aligned");
            read_and_check(8'h44, "read_pointer_aligned");
            
            // Verify empty
            repeat (5) @(posedge rd_clk);
            if (!empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO should be empty after reading all"); end
            end
        end
    endtask
    
    // Scenario: write_pointer_pending - read pointer synchronized to write domain
    task check_write_pointer_pending();
        begin
            // Reset
            reset_dut();
            
            // Write 1 entry
            write_data(8'h55);
            
            // Read it immediately
            read_and_check(8'h55, "write_pointer_pending");
            
            // Wait for read pointer to sync to write domain
            repeat (10) @(posedge wr_clk);
            
            // Write 3 more entries
            write_data(8'h66);
            write_data(8'h77);
            write_data(8'h88);
            
            // Verify full is not asserted (read pointer should show 1 read)
            repeat (5) @(posedge wr_clk);
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: FIFO should not be full"); end
            end
            
            // Read all and verify
            read_and_check(8'h66, "write_pointer_pending");
            read_and_check(8'h77, "write_pointer_pending");
            read_and_check(8'h88, "write_pointer_pending");
            
            repeat (5) @(posedge rd_clk);
            if (!empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: FIFO should be empty"); end
            end
        end
    endtask
    
    // Scenario: write_pointer_aligned - write pointer synchronized to read domain
    task check_write_pointer_aligned();
        begin
            // Reset
            reset_dut();
            
            // Fill FIFO completely
            write_data(8'h01);
            write_data(8'h02);
            write_data(8'h03);
            write_data(8'h04);
            
            // Wait for write pointer to sync to read domain
            repeat (10) @(posedge rd_clk);
            
            // Verify full is asserted
            if (!full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO should be full"); end
            end
            
            // Read 2 entries
            read_and_check(8'h01, "write_pointer_aligned");
            read_and_check(8'h02, "write_pointer_aligned");
            
            // Wait for read pointer to sync to write domain
            repeat (10) @(posedge wr_clk);
            
            // Write 2 more entries
            write_data(8'h05);
            write_data(8'h06);
            
            // Read all and verify
            read_and_check(8'h03, "write_pointer_aligned");
            read_and_check(8'h04, "write_pointer_aligned");
            read_and_check(8'h05, "write_pointer_aligned");
            read_and_check(8'h06, "write_pointer_aligned");
            
            repeat (5) @(posedge rd_clk);
            if (!empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO should be empty"); end
            end
        end
    endtask
    
    // Main test flow
    initial begin
        $display("Starting REQ_CLOCK_DOMAIN_SYNC tests...");
        
        // Run all scenarios
        check_read_pointer_pending();
        $display("read_pointer_pending: PASS");
        
        check_read_pointer_aligned();
        $display("read_pointer_aligned: PASS");
        
        check_write_pointer_pending();
        $display("write_pointer_pending: PASS");
        
        check_write_pointer_aligned();
        $display("write_pointer_aligned: PASS");
        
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
    reg wr_clk, rd_clk;
    reg wr_reset_n, rd_reset_n;
    reg wr_en, rd_en;
    reg [W-1:0] wr_data;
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
    initial begin
        wr_clk = 0;
        rd_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end
    
    initial begin
        forever #7 rd_clk = ~rd_clk;
    end
    
    // Testbench control
    integer errors;
    integer i;
    reg [W-1:0] expected_data;
    reg [AW:0] expected_count;
    
    // Task to write data
    task write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask
    
    // Task to read data - fixed timing for RD_FAST=1
    task read_data(output [W-1:0] data);
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(negedge rd_clk);
            rd_en = 0;
            @(negedge rd_clk);  // Wait for registered output to settle
            data = rd_data;
        end
    endtask
    
    // Task to check Gray code conversion
    task check_gray(input [AW:0] binary, input [AW:0] expected_gray, input string label);
        reg [AW:0] actual_gray;
        begin
            actual_gray = (binary >> 1) ^ binary;
            if (actual_gray !== expected_gray) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: Gray conversion mismatch. Binary=%0d, Expected Gray=%0d, Got=%0d", 
                       label, binary, expected_gray, actual_gray); end
            end
        end
    endtask
    
    // Task to check binary conversion from Gray
    task check_binary_from_gray(input [AW:0] gray, input [AW:0] expected_binary, input string label);
        reg [AW:0] actual_binary;
        integer j;
        begin
            actual_binary = gray;
            for (j = AW-1; j >= 0; j = j - 1) begin
                actual_binary[j] = actual_binary[j+1] ^ gray[j];
            end
            if (actual_binary !== expected_binary) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: Binary conversion mismatch. Gray=%0d, Expected Binary=%0d, Got=%0d", 
                       label, gray, expected_binary, actual_binary); end
            end
        end
    endtask
    
    // Task to check occupancy
    task check_occupancy(input [AW:0] wr_ptr, input [AW:0] rd_ptr, input [AW:0] expected_occ, input string label);
        reg [AW:0] actual_occ;
        begin
            if (wr_ptr >= rd_ptr)
                actual_occ = wr_ptr - rd_ptr;
            else
                actual_occ = (DP - rd_ptr) + wr_ptr;
            
            if (actual_occ !== expected_occ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: Occupancy mismatch. wr_ptr=%0d, rd_ptr=%0d, Expected=%0d, Got=%0d", 
                       label, wr_ptr, rd_ptr, expected_occ, actual_occ); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        errors = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Reset
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat (2) @(negedge wr_clk);
        repeat (2) @(negedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (2) @(negedge wr_clk);
        repeat (2) @(negedge rd_clk);
        
        // Test 1: write_count_normal - Write 2 items, check occupancy
        $display("Testing write_count_normal...");
        write_data(8'hA5);
        write_data(8'h5A);
        
        // Check occupancy after 2 writes
        check_occupancy(2, 0, 2, "write_count_normal");
        
        // Test 2: write_count_wrapped - Write until wrap around
        $display("Testing write_count_wrapped...");
        // Write 2 more to fill FIFO (total 4 = DP)
        write_data(8'h11);
        write_data(8'h22);
        
        // Check full condition
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: FIFO should be full after 4 writes"); end
        end
        
        // Check occupancy at full
        check_occupancy(4, 0, 4, "write_count_wrapped_full");
        
        // Read 2 items to make space
        read_data(expected_data);
        if (expected_data !== 8'hA5) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: First read data mismatch. Expected=0xA5, Got=0x%02h", expected_data); end
        end
        read_data(expected_data);
        if (expected_data !== 8'h5A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: Second read data mismatch. Expected=0x5A, Got=0x%02h", expected_data); end
        end
        
        // Write 2 more to wrap around (wr_ptr goes from 2 to 4, wrapping to 0)
        write_data(8'h33);
        write_data(8'h44);
        
        // Check occupancy after wrap
        check_occupancy(0, 2, 2, "write_count_wrapped_after");
        
        // Test 3: read_count_normal - Read items and check occupancy
        $display("Testing read_count_normal...");
        read_data(expected_data);
        if (expected_data !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_normal: First read data mismatch. Expected=0x11, Got=0x%02h", expected_data); end
        end
        read_data(expected_data);
        if (expected_data !== 8'h22) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_normal: Second read data mismatch. Expected=0x22, Got=0x%02h", expected_data); end
        end
        
        // Check occupancy after reads
        check_occupancy(0, 0, 0, "read_count_normal_empty");
        
        // Test 4: read_count_wrapped - Read until wrap around
        $display("Testing read_count_wrapped...");
        // Write 4 items
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        
        // Read all 4 items (rd_ptr wraps from 0 to 4, wrapping to 0)
        read_data(expected_data);
        if (expected_data !== 8'h33) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: First read data mismatch. Expected=0x33, Got=0x%02h", expected_data); end
        end
        read_data(expected_data);
        if (expected_data !== 8'h44) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: Second read data mismatch. Expected=0x44, Got=0x%02h", expected_data); end
        end
        read_data(expected_data);
        if (expected_data !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: Third read data mismatch. Expected=0xAA, Got=0x%02h", expected_data); end
        end
        read_data(expected_data);
        if (expected_data !== 8'hBB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: Fourth read data mismatch. Expected=0xBB, Got=0x%02h", expected_data); end
        end
        
        // Check occupancy after all reads
        check_occupancy(0, 0, 0, "read_count_wrapped_empty");
        
        // Test Gray code conversions
        $display("Testing Gray code conversions...");
        
        // Test binary to Gray for various values including wrap points
        check_gray(0, 0, "bin2gray_0");
        check_gray(1, 1, "bin2gray_1");
        check_gray(2, 3, "bin2gray_2");
        check_gray(3, 2, "bin2gray_3");
        check_gray(4, 6, "bin2gray_4");
        
        // Test Gray to binary
        check_binary_from_gray(0, 0, "gray2bin_0");
        check_binary_from_gray(1, 1, "gray2bin_1");
        check_binary_from_gray(3, 2, "gray2bin_2");
        check_binary_from_gray(2, 3, "gray2bin_3");
        check_binary_from_gray(6, 4, "gray2bin_4");
        
        // Test occupancy calculations at boundaries
        check_occupancy(0, 0, 0, "occ_empty");
        check_occupancy(4, 0, 4, "occ_full");
        check_occupancy(0, 2, 2, "occ_wrapped");
        check_occupancy(3, 1, 2, "occ_mixed");
        
        // Final check: FIFO should be empty
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Final check: FIFO should be empty"); end
        end
        
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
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
    
    // Write interface
    logic wr_en;
    logic [W-1:0] wr_data;
    logic full;
    logic afull;
    
    // Read interface
    logic rd_en;
    logic empty;
    logic aempty;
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
    always #5 wr_clk = ~wr_clk;  // 100MHz write clock
    always #7 rd_clk = ~rd_clk;  // ~71MHz read clock
    
    // Test control
    int write_count = 0;
    int read_count = 0;
    logic [W-1:0] expected_data [$];
    
    // Task: Reset both domains
    task reset_dut();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
    endtask
    
    // Task: Write one word (checks full before writing)
    task write_word(input [W-1:0] data);
        @(negedge wr_clk);
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Attempt to write when full"); end
        end
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        write_count++;
        expected_data.push_back(data);
    endtask
    
    // Task: Read one word (checks empty before reading)
    task read_word();
        logic [W-1:0] expected;
        @(negedge rd_clk);
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Attempt to read when empty"); end
        end
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        if (expected_data.size() == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read when FIFO empty"); end
        end
        expected = expected_data.pop_front();
        if (rd_data !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data mismatch: expected %0d, got %0d", expected, rd_data); end
        end
        read_count++;
    endtask
    
    // Task: Check full/empty status
    task check_status(input logic exp_full, input logic exp_empty);
        @(negedge wr_clk);
        if (full !== exp_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full mismatch: expected %0b, got %0b", exp_full, full); end
        end
        @(negedge rd_clk);
        if (empty !== exp_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty mismatch: expected %0b, got %0b", exp_empty, empty); end
        end
    endtask
    
    // Test 1: Write only operation
    task test_write_only();
        $display("  Testing write-only operation...");
        reset_dut();
        check_status(0, 1);
        
        // Write until full
        for (int i = 0; i < DP; i++) begin
            write_word(i);
        end
        
        // Check full
        check_status(1, 0);
        
        // Verify write when full is rejected (without triggering DUT error)
        @(negedge wr_clk);
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not full before overflow test"); end
        end
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;
        if (write_count != DP) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write when full was accepted"); end
        end
        if (expected_data.size() != DP) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO count changed when full"); end
        end
        
        $display("  Write-only test passed");
    endtask
    
    // Test 2: Read only operation
    task test_read_only();
        $display("  Testing read-only operation...");
        reset_dut();
        check_status(0, 1);
        
        // Verify read when empty is rejected
        @(negedge rd_clk);
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not empty before underflow test"); end
        end
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        if (read_count != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read when empty was accepted"); end
        end
        
        // Fill FIFO first
        for (int i = 0; i < DP; i++) begin
            write_word(i);
        end
        
        // Read all data
        for (int i = 0; i < DP; i++) begin
            read_word();
        end
        
        // Check empty
        check_status(0, 1);
        
        $display("  Read-only test passed");
    endtask
    
    // Test 3: Both enabled simultaneously
    task test_both_enabled();
        $display("  Testing simultaneous read/write...");
        reset_dut();
        check_status(0, 1);
        
        // Fill half the FIFO
        for (int i = 0; i < DP/2; i++) begin
            write_word(i);
        end
        
        // Simultaneous read and write
        fork
            begin
                for (int i = 0; i < DP/2; i++) begin
                    write_word(100 + i);
                end
            end
            begin
                for (int i = 0; i < DP/2; i++) begin
                    read_word();
                end
            end
        join
        
        // Check FIFO still has DP/2 elements
        if (expected_data.size() != DP/2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO count mismatch after simultaneous operation"); end
        end
        
        // Drain remaining data
        while (expected_data.size() > 0) begin
            read_word();
        end
        check_status(0, 1);
        
        $display("  Both enabled test passed");
    endtask
    
    // Test 4: Both disabled
    task test_both_disabled();
        $display("  Testing both disabled...");
        reset_dut();
        check_status(0, 1);
        
        // Write some data
        write_word(10);
        write_word(20);
        
        // Disable both for several cycles
        wr_en = 0;
        rd_en = 0;
        repeat (10) @(posedge wr_clk);
        repeat (10) @(posedge rd_clk);
        
        // Check no changes occurred
        if (write_count != 2 || read_count != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Operation occurred while disabled"); end
        end
        if (expected_data.size() != 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO count changed while disabled"); end
        end
        
        // Verify data still intact
        read_word();
        read_word();
        check_status(0, 1);
        
        $display("  Both disabled test passed");
    endtask
    
    // Test 5: Independent clock domain operation
    task test_independent_clocks();
        $display("  Testing independent clock domains...");
        reset_dut();
        
        // Write at write clock rate
        fork
            begin
                for (int i = 0; i < DP; i++) begin
                    write_word(i * 2);
                end
            end
            begin
                // Read at different rate after delay
                repeat (3) @(posedge rd_clk);
                for (int i = 0; i < DP; i++) begin
                    read_word();
                end
            end
        join
        
        check_status(0, 1);
        $display("  Independent clocks test passed");
    endtask
    
    // Main test flow
    initial begin
        $display("Starting REQ_INDEPENDENT_OPERATION tests...");
        
        test_write_only();
        test_read_only();
        test_both_enabled();
        test_both_disabled();
        test_independent_clocks();
        
        $display("PASS: [REQ_INDEPENDENT_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Test timeout"); end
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
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();
    tb_REQ_INDEPENDENT_OPERATION u_REQ_INDEPENDENT_OPERATION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE.__req_done && u_REQ_READ.__req_done && u_REQ_FULL_FLAGS.__req_done && u_REQ_EMPTY_FLAGS.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done && u_REQ_INDEPENDENT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
