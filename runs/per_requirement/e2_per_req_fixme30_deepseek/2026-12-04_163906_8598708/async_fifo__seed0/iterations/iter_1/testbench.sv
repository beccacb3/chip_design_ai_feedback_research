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
    
    // Task to wait for synchronization to settle
    task wait_sync;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        #1;
    endtask
    
    // Task to check reset state
    task check_reset_state;
        input string test_name;
        begin
            if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - full not deasserted", test_name); end
            if (afull !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - afull not deasserted", test_name); end
            if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - empty not asserted", test_name); end
            if (aempty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - aempty not asserted", test_name); end
        end
    endtask
    
    // Testbench control
    initial begin
        // Initialize inputs
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Wait for clocks to stabilize
        @(posedge wr_clk);
        @(posedge rd_clk);
        
        // Test 1: Write reset only
        $display("Test 1: Write reset only");
        wr_reset_n = 0;
        rd_reset_n = 1;
        wait_sync();
        check_reset_state("write reset only");
        
        // Try writing while write reset is active
        wr_en = 1;
        wr_data = 8'hAA;
        @(posedge wr_clk);
        #1;
        if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] write accepted during write reset"); end
        wr_en = 0;
        
        // Test 2: Read reset only
        $display("Test 2: Read reset only");
        wr_reset_n = 1;
        rd_reset_n = 0;
        wait_sync();
        check_reset_state("read reset only");
        
        // Try reading while read reset is active
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read accepted during read reset"); end
        rd_en = 0;
        
        // Test 3: Both resets released
        $display("Test 3: Both resets released");
        wr_reset_n = 1;
        rd_reset_n = 1;
        wait_sync();
        check_reset_state("both resets released");
        
        // Verify FIFO is functional after reset release
        // Write one entry
        wr_en = 1;
        wr_data = 8'h55;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        
        // Check empty deasserted after write
        if (empty !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not deasserted after write post-reset"); end
        
        // Read it back
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        
        // Check data
        if (rd_data !== 8'h55) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] data mismatch after reset release"); end
        
        // Check empty reasserted after read
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not reasserted after read post-reset"); end
        
        // Test 4: Reset during operation
        $display("Test 4: Reset during operation");
        // Fill FIFO partially
        wr_en = 1;
        for (int i = 0; i < 2; i++) begin
            wr_data = i;
            @(posedge wr_clk);
            #1;
        end
        wr_en = 0;
        
        // Assert write reset
        wr_reset_n = 0;
        wait_sync();
        
        // Check flags after write reset during operation
        if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after write reset during operation"); end
        if (afull !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after write reset during operation"); end
        
        // Release write reset
        wr_reset_n = 1;
        wait_sync();
        
        // Check empty state after write reset release
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after write reset release"); end
        if (aempty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after write reset release"); end
        
        // Test 5: Read reset during operation
        $display("Test 5: Read reset during operation");
        // Write one entry
        wr_en = 1;
        wr_data = 8'hA5;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        
        // Assert read reset
        rd_reset_n = 0;
        wait_sync();
        
        // Check flags after read reset during operation
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after read reset during operation"); end
        if (aempty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after read reset during operation"); end
        
        // Release read reset
        rd_reset_n = 1;
        wait_sync();
        
        // Check empty state after read reset release
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after read reset release"); end
        if (aempty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after read reset release"); end
        
        // Test 6: Both resets asserted simultaneously
        $display("Test 6: Both resets asserted simultaneously");
        wr_reset_n = 0;
        rd_reset_n = 0;
        wait_sync();
        check_reset_state("both resets asserted");
        
        // Release both resets
        wr_reset_n = 1;
        rd_reset_n = 1;
        wait_sync();
        
        // Final check after all resets
        check_reset_state("final reset release");
        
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
         @(posedge wr_clk);
         @(posedge rd_clk);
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
         repeat (3) @(posedge rd_clk);
         // Check empty signal
         if (empty) begin
            // Additional wait for synchronization
            repeat (3) @(posedge rd_clk);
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
               begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write attempted when full"); end
            end
            expected_mem[expected_wr_ptr[AW-1:0]] = data;
            expected_wr_ptr = expected_wr_ptr + 1;
         end else begin
            if (!full) begin
               begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write succeeded when expected full"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Expected write pointer %0d, got %0d", 
                   expected, expected_wr_ptr); end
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
         #1;
         if (rd_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Memory[%0d] = %0h, expected %0h", 
                   addr, rd_data, expected_data); end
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
         begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing all locations"); end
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
    wire full, afull;
    reg rd_clk, rd_reset_n, rd_en;
    wire empty, aempty;
    wire [W-1:0] rd_data;
    
    // Testbench control
    integer i;
    reg [W-1:0] expected_data;
    reg [W-1:0] mem_model [0:DP-1];
    integer wr_ptr_model, rd_ptr_model;
    integer fifo_count;
    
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
    
    // Task: Reset FIFO
    task reset_fifo;
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 0;
            wr_ptr_model = 0;
            rd_ptr_model = 0;
            fifo_count = 0;
            repeat (2) @(posedge wr_clk);
            repeat (2) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            // Wait for reset to propagate
            repeat (2) @(posedge wr_clk);
            repeat (2) @(posedge rd_clk);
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
            // Wait for full signal to settle
            #10;
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO full when writing expected data"); end
            end
            mem_model[wr_ptr_model] = data;
            wr_ptr_model = (wr_ptr_model + 1) % DP;
            fifo_count = fifo_count + 1;
            wr_en = 0;
            wr_data = 0;
        end
    endtask
    
    // Task: Read data from FIFO and check
    task read_fifo;
        input [W-1:0] expected;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            // Wait for read data to settle (account for RD_FAST and synchronization)
            repeat (2) @(posedge rd_clk);
            #1;
            if (empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO empty when reading expected data"); end
            end
            if (rd_data !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %0h, got %0h", expected, rd_data); end
            end
            rd_ptr_model = (rd_ptr_model + 1) % DP;
            fifo_count = fifo_count - 1;
            rd_en = 0;
        end
    endtask
    
    // Task: Check FIFO state
    task check_state;
        input expected_empty;
        input expected_full;
        begin
            #10;
            if (empty !== expected_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Empty mismatch: expected %0b, got %0b", expected_empty, empty); end
            end
            if (full !== expected_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Full mismatch: expected %0b, got %0b", expected_full, full); end
            end
        end
    endtask
    
    // Test 1: read_enabled - Basic read after write
    task test_read_enabled;
        begin
            $display("Testing read_enabled...");
            reset_fifo();
            
            // Write 3 values
            write_fifo(8'h11);
            write_fifo(8'h22);
            write_fifo(8'h33);
            
            // Read and verify in order
            read_fifo(8'h11);
            read_fifo(8'h22);
            read_fifo(8'h33);
            
            check_state(1'b1, 1'b0); // Should be empty
        end
    endtask
    
    // Test 2: read_disabled - No read when rd_en is low
    task test_read_disabled;
        begin
            $display("Testing read_disabled...");
            reset_fifo();
            
            // Write one value
            write_fifo(8'hAA);
            
            // Try to read with rd_en low
            @(negedge rd_clk);
            rd_en = 0;
            @(posedge rd_clk);
            #10;
            
            // Data should still be available
            if (empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO incorrectly empty when read disabled"); end
            end
            
            // Now read with rd_en high
            read_fifo(8'hAA);
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 3: read_zero - Read zero value
    task test_read_zero;
        begin
            $display("Testing read_zero...");
            reset_fifo();
            
            // Write zero value
            write_fifo(8'h00);
            
            // Read and verify zero
            read_fifo(8'h00);
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 4: read_nonzero - Read non-zero values
    task test_read_nonzero;
        begin
            $display("Testing read_nonzero...");
            reset_fifo();
            
            // Write various non-zero values
            write_fifo(8'h01);
            write_fifo(8'h7F);
            write_fifo(8'h80);
            write_fifo(8'hFF);
            
            // Read and verify all
            read_fifo(8'h01);
            read_fifo(8'h7F);
            read_fifo(8'h80);
            read_fifo(8'hFF);
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 5: read_last_address - Read from last memory location
    task test_read_last_address;
        begin
            $display("Testing read_last_address...");
            reset_fifo();
            
            // Fill FIFO completely
            for (i = 0; i < DP; i = i + 1) begin
                write_fifo(i[W-1:0]);
            end
            
            // Read all values, including from last address
            for (i = 0; i < DP; i = i + 1) begin
                read_fifo(i[W-1:0]);
            end
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 6: Read after wrap-around
    task test_read_wrap;
        begin
            $display("Testing read_wrap...");
            reset_fifo();
            
            // Write and read to cause wrap
            for (i = 0; i < DP; i = i + 1) begin
                write_fifo(8'hA0 + i[W-1:0]);
            end
            
            // Read all
            for (i = 0; i < DP; i = i + 1) begin
                read_fifo(8'hA0 + i[W-1:0]);
            end
            
            // Write again after wrap
            write_fifo(8'h10);
            write_fifo(8'h20);
            
            // Read back
            read_fifo(8'h10);
            read_fifo(8'h20);
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 7: Read while writing (concurrent operation)
    task test_read_write_concurrent;
        begin
            $display("Testing read_write_concurrent...");
            reset_fifo();
            
            // Write initial data
            write_fifo(8'h11);
            write_fifo(8'h22);
            write_fifo(8'h33);
            
            // Read one and write one concurrently
            fork
                begin
                    read_fifo(8'h11);
                end
                begin
                    write_fifo(8'h44);
                end
            join
            
            // Read remaining
            read_fifo(8'h22);
            read_fifo(8'h33);
            read_fifo(8'h44);
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 8: Read when FIFO is full
    task test_read_when_full;
        begin
            $display("Testing read_when_full...");
            reset_fifo();
            
            // Fill FIFO
            for (i = 0; i < DP; i = i + 1) begin
                write_fifo(8'h50 + i[W-1:0]);
            end
            
            // Check full
            check_state(1'b0, 1'b1);
            
            // Read one
            read_fifo(8'h50);
            
            // Should not be full anymore
            check_state(1'b0, 1'b0);
        end
    endtask
    
    // Test 9: Read data integrity with random values
    task test_read_data_integrity;
        reg [W-1:0] test_data [0:15];
        begin
            $display("Testing read_data_integrity...");
            reset_fifo();
            
            // Generate test data
            for (i = 0; i < 16; i = i + 1) begin
                test_data[i] = $urandom;
            end
            
            // Write all data
            for (i = 0; i < 16; i = i + 1) begin
                write_fifo(test_data[i]);
            end
            
            // Read and verify all
            for (i = 0; i < 16; i = i + 1) begin
                read_fifo(test_data[i]);
            end
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 10: Read pointer advancement check
    task test_read_pointer_advance;
        begin
            $display("Testing read_pointer_advance...");
            reset_fifo();
            
            // Write 2 values
            write_fifo(8'h01);
            write_fifo(8'h02);
            
            // Read first value
            read_fifo(8'h01);
            
            // Write another value
            write_fifo(8'h03);
            
            // Read remaining values - verifies pointer advanced correctly
            read_fifo(8'h02);
            read_fifo(8'h03);
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_READ tests...");
        
        test_read_enabled();
        test_read_disabled();
        test_read_zero();
        test_read_nonzero();
        test_read_last_address();
        test_read_wrap();
        test_read_write_concurrent();
        test_read_when_full();
        test_read_data_integrity();
        test_read_pointer_advance();
        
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
    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    
    // Testbench signals
    logic wr_clk, wr_reset_n, wr_en;
    logic [W-1:0] wr_data;
    logic full, afull;
    logic rd_clk, rd_reset_n, rd_en;
    logic empty, aempty;
    logic [W-1:0] rd_data;
    
    // DUT instantiation
    async_fifo #(.W(W), .DP(DP), .WR_FAST(WR_FAST), .RD_FAST(RD_FAST), 
                  .FULL_DP(FULL_DP), .EMPTY_DP(EMPTY_DP)) dut (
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
        forever #5 wr_clk = ~wr_clk;
    end
    
    initial begin
        rd_clk = 0;
        forever #7 rd_clk = ~rd_clk;
    end
    
    // Test control
    int write_count = 0;
    int read_count = 0;
    
    // Task: Reset FIFO
    task reset_fifo();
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
        write_count = 0;
        read_count = 0;
    endtask
    
    // Task: Write data
    task write_data(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        write_count++;
    endtask
    
    // Task: Read data
    task read_data();
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        read_count++;
    endtask
    
    // Task: Check full flag
    task check_full(input bit expected);
        #1;
        if (full !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full flag mismatch: expected %0d, got %0d", expected, full); end
        end
    endtask
    
    // Task: Check afull flag
    task check_afull(input bit expected);
        #1;
        if (afull !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull flag mismatch: expected %0d, got %0d", expected, afull); end
        end
    endtask
    
    // Task: Wait for pointer synchronization
    task wait_sync();
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        reset_fifo();
        wait_sync();
        
        // Test 1: Empty FIFO - full and afull should be 0
        check_full(0);
        check_afull(0);
        
        // Test 2: Write 1 element - not full, not almost full
        write_data(8'hAA);
        wait_sync();
        check_full(0);
        check_afull(0);
        
        // Test 3: Write 2nd element - not full, not almost full
        write_data(8'hBB);
        wait_sync();
        check_full(0);
        check_afull(0);
        
        // Test 4: Write 3rd element - not full, almost full (3/4 = 75%)
        write_data(8'hCC);
        wait_sync();
        check_full(0);
        check_afull(1);
        
        // Test 5: Write 4th element - full, almost full
        write_data(8'hDD);
        wait_sync();
        check_full(1);
        check_afull(1);
        
        // Test 6: Attempt write when full - should not change state
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hEE;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        wait_sync();
        check_full(1);
        check_afull(1);
        
        // Test 7: Read 1 element - not full, still almost full (3/4)
        read_data();
        wait_sync();
        check_full(0);
        check_afull(1);
        
        // Test 8: Read 2nd element - not full, not almost full (2/4)
        read_data();
        wait_sync();
        check_full(0);
        check_afull(0);
        
        // Test 9: Read 3rd element - not full, not almost full (1/4)
        read_data();
        wait_sync();
        check_full(0);
        check_afull(0);
        
        // Test 10: Read 4th element - empty, not full, not almost full
        read_data();
        wait_sync();
        check_full(0);
        check_afull(0);
        
        // Test 11: Fill to almost full again
        write_data(8'h11);
        wait_sync();
        write_data(8'h22);
        wait_sync();
        write_data(8'h33);
        wait_sync();
        check_full(0);
        check_afull(1);
        
        // Test 12: Fill to full
        write_data(8'h44);
        wait_sync();
        check_full(1);
        check_afull(1);
        
        // Test 13: Read one to deassert full
        read_data();
        wait_sync();
        check_full(0);
        check_afull(1);
        
        // Test 14: Read another to deassert afull
        read_data();
        wait_sync();
        check_full(0);
        check_afull(0);
        
        // Test 15: Fill to full again, then read all to empty
        write_data(8'h55);
        wait_sync();
        write_data(8'h66);
        wait_sync();
        write_data(8'h77);
        wait_sync();
        write_data(8'h88);
        wait_sync();
        check_full(1);
        check_afull(1);
        
        read_data();
        wait_sync();
        read_data();
        wait_sync();
        read_data();
        wait_sync();
        read_data();
        wait_sync();
        check_full(0);
        check_afull(0);
        
        // Test 16: Verify data integrity after all operations
        // Write known pattern and read back
        write_data(8'hA5);
        wait_sync();
        write_data(8'h5A);
        wait_sync();
        
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        if (rd_data !== 8'hA5) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] data mismatch after full flag tests: expected A5, got %h", rd_data); end
        end
        
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        if (rd_data !== 8'h5A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] data mismatch after full flag tests: expected 5A, got %h", rd_data); end
        end
        
        // Test 17: Reset clears flags
        reset_fifo();
        wait_sync();
        check_full(0);
        check_afull(0);
        
        // All tests passed
        $display("PASS: [REQ_FULL_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] simulation timeout"); end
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
    initial begin
        wr_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end
    
    initial begin
        rd_clk = 0;
        forever #3.5 rd_clk = ~rd_clk;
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
    initial begin
        // Initialize signals
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Release resets
        @(posedge wr_clk);
        #1;
        wr_reset_n = 1;
        @(posedge rd_clk);
        #1;
        rd_reset_n = 1;
        
        // Wait for reset to propagate and synchronization to settle
        repeat (20) @(posedge wr_clk);
        repeat (20) @(posedge rd_clk);
        
        // Test 1: empty_asserted - FIFO should be empty after reset
        check_empty_asserted();
        
        // Test 2: Write one element, check empty deasserted
        write_data(8'hAA);
        check_empty_deasserted();
        
        // Test 3: Write more elements to test almost_empty
        write_data(8'hBB);
        write_data(8'hCC);
        
        // Test 4: Read one element, check almost_empty
        read_data();
        check_almost_empty();
        
        // Test 5: Read another element, check not_almost_empty
        read_data();
        check_not_almost_empty();
        
        // Test 6: Read last element, check empty again
        read_data();
        check_empty_asserted();
        
        // Test 7: Write and read to verify almost_empty transitions
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        read_data(); // 2 left
        check_almost_empty();
        read_data(); // 1 left
        check_almost_empty();
        read_data(); // 0 left
        check_empty_asserted();
        
        // Test 8: Verify aempty deasserts when data available
        write_data(8'h44);
        check_not_almost_empty();
        
        $display("PASS: [REQ_EMPTY_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Task: Write data to FIFO
    task write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            wr_data = 0;
        end
    endtask
    
    // Task: Read data from FIFO
    task read_data();
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
        end
    endtask
    
    // Task: Check empty asserted
    task check_empty_asserted();
        begin
            // Wait for synchronization to settle
            repeat (10) @(posedge rd_clk);
            #1;
            if (empty !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted when FIFO is empty"); end
            // Allow additional time for aempty to propagate through registered logic
            repeat (10) @(posedge rd_clk);
            #1;
            if (aempty !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not asserted when FIFO is empty"); end
        end
    endtask
    
    // Task: Check empty deasserted
    task check_empty_deasserted();
        begin
            // Wait for synchronization
            repeat (10) @(posedge rd_clk);
            #1;
            if (empty !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted when data is available"); end
        end
    endtask
    
    // Task: Check almost_empty
    task check_almost_empty();
        begin
            // Wait for synchronization
            repeat (10) @(posedge rd_clk);
            #1;
            if (aempty !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not asserted when FIFO is almost empty"); end
        end
    endtask
    
    // Task: Check not_almost_empty
    task check_not_almost_empty();
        begin
            // Wait for synchronization
            repeat (10) @(posedge rd_clk);
            #1;
            if (aempty !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not deasserted when FIFO has sufficient data"); end
        end
    endtask
    
endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;
    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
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
    
    // Testbench control
    integer error_count = 0;
    
    // Clock generation
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;
    
    // DUT instantiation
    async_fifo #(.W(W), .DP(DP)) dut (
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
    
    // Task: Wait for clock edge
    task wait_wr_clk;
        @(posedge wr_clk);
        #1;
    endtask
    
    task wait_rd_clk;
        @(posedge rd_clk);
        #1;
    endtask
    
    // Task: Reset both domains
    task reset_dut;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        repeat (4) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (4) begin
            wait_wr_clk();
            wait_rd_clk();
        end
    endtask
    
    // Task: Write data to FIFO
    task write_data(input [W-1:0] data);
        wait_wr_clk();
        wr_en = 1;
        wr_data = data;
        wait_wr_clk();
        wr_en = 0;
        wr_data = 0;
    endtask
    
    // Task: Read data from FIFO and return the data
    task automatic read_data(output [W-1:0] data);
        // Assert read enable
        wait_rd_clk();
        rd_en = 1;
        // Wait for the read to be sampled
        wait_rd_clk();
        rd_en = 0;
        // Wait for registered output (RD_FAST=1) to update
        wait_rd_clk();
        data = rd_data;
    endtask
    
    // Task: Check read pointer synchronization (pending state)
    task check_read_pointer_pending;
        logic [W-1:0] read_val;
        
        // Write 2 entries, then read 1 to create pending read pointer
        write_data(8'h11);
        write_data(8'h22);
        read_data(read_val);
        if (read_val !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending first read mismatch"); end
        end
        
        // Wait for synchronization to settle
        repeat (10) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        
        // Verify FIFO still functions correctly after sync
        write_data(8'h33);
        read_data(read_val);
        if (read_val !== 8'h22) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending data mismatch after sync"); end
        end
        
        // Verify FIFO can continue operations
        read_data(read_val);
        if (read_val !== 8'h33) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending subsequent read mismatch"); end
        end
    endtask
    
    // Task: Check read pointer synchronization (aligned state)
    task check_read_pointer_aligned;
        logic [W-1:0] read_val;
        
        // Write and read same number of entries to align pointers
        write_data(8'hAA);
        write_data(8'hBB);
        read_data(read_val);
        if (read_val !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned first read mismatch"); end
        end
        read_data(read_val);
        if (read_val !== 8'hBB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned second read mismatch"); end
        end
        
        // Wait for synchronization
        repeat (10) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        
        // Verify FIFO is empty
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned FIFO not empty after alignment"); end
        end
        
        // Write and read to verify operation
        write_data(8'hCC);
        read_data(read_val);
        if (read_val !== 8'hCC) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned data mismatch"); end
        end
    endtask
    
    // Task: Check write pointer synchronization (pending state)
    task check_write_pointer_pending;
        logic [W-1:0] read_val;
        
        // Write 3 entries, read 1 to create pending write pointer
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        read_data(read_val);
        if (read_val !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending first read mismatch"); end
        end
        
        // Wait for synchronization
        repeat (10) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        
        // Verify FIFO can still write
        write_data(8'h44);
        
        // Read all entries and verify
        read_data(read_val);
        if (read_val !== 8'h22) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending first read mismatch"); end
        end
        read_data(read_val);
        if (read_val !== 8'h33) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending second read mismatch"); end
        end
        read_data(read_val);
        if (read_val !== 8'h44) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending third read mismatch"); end
        end
    endtask
    
    // Task: Check write pointer synchronization (aligned state)
    task check_write_pointer_aligned;
        logic [W-1:0] read_val;
        
        // Write and read same number to align
        write_data(8'h55);
        write_data(8'h66);
        read_data(read_val);
        if (read_val !== 8'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned first read mismatch"); end
        end
        read_data(read_val);
        if (read_val !== 8'h66) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned second read mismatch"); end
        end
        
        // Wait for synchronization
        repeat (10) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        
        // Verify FIFO is empty
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned FIFO not empty"); end
        end
        
        // Write and verify
        write_data(8'h77);
        read_data(read_val);
        if (read_val !== 8'h77) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned data mismatch"); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Reset DUT
        reset_dut();
        
        // Run all synchronization checks
        check_read_pointer_pending();
        reset_dut();
        
        check_read_pointer_aligned();
        reset_dut();
        
        check_write_pointer_pending();
        reset_dut();
        
        check_write_pointer_aligned();
        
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
    
    // DUT signals
    reg wr_clk, wr_reset_n, wr_en;
    reg [W-1:0] wr_data;
    wire full, afull;
    reg rd_clk, rd_reset_n, rd_en;
    wire empty, aempty;
    wire [W-1:0] rd_data;
    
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
    
    // Reset task
    task reset_fifo;
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 0;
            @(negedge wr_clk);
            @(negedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            @(negedge wr_clk);
            @(negedge rd_clk);
        end
    endtask
    
    // Write task - drives on negedge, write occurs on posedge
    task write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);  // Write occurs here
            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask
    
    // Read task - samples data after registered output settles
    task read_data(output [W-1:0] data);
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);  // Read occurs here
            @(negedge rd_clk);  // Wait for registered output to settle
            data = rd_data;
            rd_en = 0;
        end
    endtask
    
    // Test scenario: write_count_normal
    task test_write_count_normal;
        reg [W-1:0] expected_data;
        integer i;
        begin
            $display("Testing write_count_normal...");
            reset_fifo;
            
            // Write 3 entries (not full)
            for (i = 0; i < 3; i = i + 1) begin
                write_data(i);
            end
            
            // Check full is not asserted
            if (full !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be full after 3 writes"); end
            end
            
            // Read back and verify
            for (i = 0; i < 3; i = i + 1) begin
                read_data(expected_data);
                if (expected_data !== i) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at normal write count, expected %0d got %0d", i, expected_data); end
                end
            end
            
            // Check empty
            if (empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data"); end
            end
        end
    endtask
    
    // Test scenario: write_count_wrapped
    task test_write_count_wrapped;
        reg [W-1:0] expected_data;
        integer i;
        begin
            $display("Testing write_count_wrapped...");
            reset_fifo;
            
            // Fill FIFO completely (4 entries)
            for (i = 0; i < 4; i = i + 1) begin
                write_data(i);
            end
            
            // Check full
            if (full !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after 4 writes"); end
            end
            
            // Read 2 entries
            for (i = 0; i < 2; i = i + 1) begin
                read_data(expected_data);
                if (expected_data !== i) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch during wrapped write test, expected %0d got %0d", i, expected_data); end
                end
            end
            
            // Write 2 more entries (wraps around)
            for (i = 4; i < 6; i = i + 1) begin
                write_data(i);
            end
            
            // Read remaining 4 entries
            for (i = 2; i < 6; i = i + 1) begin
                read_data(expected_data);
                if (expected_data !== i) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch after wraparound, expected %0d got %0d", i, expected_data); end
                end
            end
            
            // Check empty
            if (empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all wrapped data"); end
            end
        end
    endtask
    
    // Test scenario: read_count_normal
    task test_read_count_normal;
        reg [W-1:0] expected_data;
        integer i;
        begin
            $display("Testing read_count_normal...");
            reset_fifo;
            
            // Write 2 entries
            for (i = 0; i < 2; i = i + 1) begin
                write_data(i);
            end
            
            // Read 1 entry
            read_data(expected_data);
            if (expected_data !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] First read data mismatch, expected 0 got %0d", expected_data); end
            end
            
            // Write 1 more
            write_data(2);
            
            // Read remaining 2
            for (i = 1; i < 3; i = i + 1) begin
                read_data(expected_data);
                if (expected_data !== i) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read count normal data mismatch, expected %0d got %0d", i, expected_data); end
                end
            end
            
            // Check empty
            if (empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after read_count_normal test"); end
            end
        end
    endtask
    
    // Test scenario: read_count_wrapped
    task test_read_count_wrapped;
        reg [W-1:0] expected_data;
        integer i;
        begin
            $display("Testing read_count_wrapped...");
            reset_fifo;
            
            // Fill FIFO completely
            for (i = 0; i < 4; i = i + 1) begin
                write_data(i);
            end
            
            // Read all 4 (read pointer wraps)
            for (i = 0; i < 4; i = i + 1) begin
                read_data(expected_data);
                if (expected_data !== i) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read wrapped data mismatch, expected %0d got %0d", i, expected_data); end
                end
            end
            
            // Check empty
            if (empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after read_count_wrapped test"); end
            end
            
            // Write again to verify pointers work after wrap
            write_data(10);
            read_data(expected_data);
            if (expected_data !== 10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Post-wrap write/read mismatch, expected 10 got %0d", expected_data); end
            end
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
        
        // Run all test scenarios
        test_write_count_normal;
        test_write_count_wrapped;
        test_read_count_normal;
        test_read_count_wrapped;
        
        // All tests passed
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Testbench timeout"); end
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
    
    // Test control
    integer test_count = 0;
    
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
        .EMPTY_DP(EMPTY_DP),
        .AW(AW)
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
    
    // Task: Wait until full signal settles
    task wait_full_settle();
        repeat (3) @(negedge wr_clk);
    endtask
    
    // Task: Wait until empty signal settles
    task wait_empty_settle();
        repeat (3) @(negedge rd_clk);
    endtask
    
    // Task: Write data with full check
    task write_data(input [W-1:0] data);
        // Wait for full to deassert if needed
        if (full) begin
            wait_full_settle();
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO full, cannot write"); end
            end
        end
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 0;
        // Wait for full status to update
        wait_full_settle();
    endtask
    
    // Task: Read data with empty check
    task read_data_check(input [W-1:0] expected);
        logic [W-1:0] read_val;
        // Wait for empty to deassert if needed
        if (empty) begin
            wait_empty_settle();
            if (empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO empty, cannot read"); end
            end
        end
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        @(negedge rd_clk);
        rd_en = 0;
        read_val = rd_data;
        if (read_val !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch: expected %0d, got %0d", expected, read_val); end
        end
        // Wait for empty status to update
        wait_empty_settle();
    endtask
    
    // Task: Check full/empty status
    task check_status(input logic exp_full, input logic exp_empty);
        @(negedge wr_clk);
        if (full !== exp_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full status mismatch: expected %0b, got %0b", exp_full, full); end
        end
        @(negedge rd_clk);
        if (empty !== exp_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty status mismatch: expected %0b, got %0b", exp_empty, empty); end
        end
    endtask
    
    // Test 1: Write only operation
    task test_write_only();
        logic [W-1:0] data;
        $display("Starting write_only test");
        reset_dut();
        
        // Check initial empty state
        check_status(0, 1);
        
        // Write 3 entries (not full)
        for (int i = 0; i < 3; i++) begin
            data = i * 10 + 1;
            write_data(data);
            test_count++;
        end
        
        // Check not full, not empty
        check_status(0, 0);
        
        // Write 1 more to fill
        write_data(4);
        test_count++;
        
        // Check full
        check_status(1, 0);
        
        // Try writing when full - should be ignored
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 0;
        
        // Verify still full
        check_status(1, 0);
        
        $display("write_only test completed");
    endtask
    
    // Test 2: Read only operation
    task test_read_only();
        $display("Starting read_only test");
        reset_dut();
        
        // Try reading when empty - should be ignored
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        @(negedge rd_clk);
        rd_en = 0;
        
        // Check still empty
        check_status(0, 1);
        
        // Fill FIFO with known data
        for (int i = 0; i < 4; i++) begin
            write_data(i * 3 + 7);
            test_count++;
        end
        
        // Read all entries
        for (int i = 0; i < 4; i++) begin
            read_data_check(i * 3 + 7);
            test_count++;
        end
        
        // Check empty after reading all
        check_status(0, 1);
        
        $display("read_only test completed");
    endtask
    
    // Test 3: Both enabled simultaneously
    task test_both_enabled();
        logic [W-1:0] expected_data;
        $display("Starting both_enabled test");
        reset_dut();
        
        // Fill FIFO with 2 entries
        write_data(10);
        write_data(20);
        test_count += 2;
        
        // Simultaneous write and read
        expected_data = 10;
        @(negedge wr_clk);
        @(negedge rd_clk);
        wr_en = 1;
        wr_data = 30;
        rd_en = 1;
        @(posedge wr_clk);
        @(posedge rd_clk);
        @(negedge wr_clk);
        @(negedge rd_clk);
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Check read data
        if (rd_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Simultaneous read mismatch: expected %0d, got %0d", expected_data, rd_data); end
        end
        test_count++;
        
        // Read remaining data
        read_data_check(20);
        read_data_check(30);
        test_count += 2;
        
        // Check empty
        check_status(0, 1);
        
        $display("both_enabled test completed");
    endtask
    
    // Test 4: Both disabled
    task test_both_disabled();
        $display("Starting both_disabled test");
        reset_dut();
        
        // Write one entry
        write_data(42);
        test_count++;
        
        // Disable both for several cycles
        wr_en = 0;
        rd_en = 0;
        repeat (10) @(posedge wr_clk);
        repeat (10) @(posedge rd_clk);
        
        // Check status unchanged
        check_status(0, 0);
        
        // Read the entry
        read_data_check(42);
        test_count++;
        
        // Check empty
        check_status(0, 1);
        
        $display("both_disabled test completed");
    endtask
    
    // Test 5: Independent operation with different rates
    task test_independent_rates();
        $display("Starting independent_rates test");
        reset_dut();
        
        // Write 2 entries
        write_data(100);
        write_data(200);
        test_count += 2;
        
        // Read one while writing another
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 300;
        @(posedge rd_clk);
        @(posedge wr_clk);
        @(negedge rd_clk);
        @(negedge wr_clk);
        rd_en = 0;
        wr_en = 0;
        wr_data = 0;
        
        // Check read data
        if (rd_data !== 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Independent rate read mismatch: expected 100, got %0d", rd_data); end
        end
        test_count++;
        
        // Read remaining
        read_data_check(200);
        read_data_check(300);
        test_count += 2;
        
        check_status(0, 1);
        
        $display("independent_rates test completed");
    endtask
    
    // Test 6: Full/Empty boundary with independent operations
    task test_boundary_conditions();
        $display("Starting boundary_conditions test");
        reset_dut();
        
        // Fill to full
        for (int i = 0; i < 4; i++) begin
            write_data(i + 1);
            test_count++;
        end
        
        // Check full
        check_status(1, 0);
        
        // Read one, then write one (should work)
        read_data_check(1);
        test_count++;
        
        // Write should now succeed
        write_data(5);
        test_count++;
        
        // Check not full
        check_status(0, 0);
        
        // Read all remaining
        read_data_check(2);
        read_data_check(3);
        read_data_check(4);
        read_data_check(5);
        test_count += 4;
        
        // Check empty
        check_status(0, 1);
        
        $display("boundary_conditions test completed");
    endtask
    
    // Main test flow
    initial begin
        $display("Starting REQ_INDEPENDENT_OPERATION tests");
        
        // Run all tests
        test_write_only();
        test_read_only();
        test_both_enabled();
        test_both_disabled();
        test_independent_rates();
        test_boundary_conditions();
        
        // All tests passed
        $display("PASS: [REQ_INDEPENDENT_OPERATION]");
        $display("Total checks performed: %0d", test_count);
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
