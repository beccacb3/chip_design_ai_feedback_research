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
    reg wr_clk, rd_clk;
    reg wr_reset_n, rd_reset_n;
    reg wr_en, rd_en;
    reg [W-1:0] wr_data;
    wire [W-1:0] rd_data;
    wire full, empty, afull, aempty;
    
    // Expected values
    reg [W-1:0] expected_mem [0:DP-1];
    reg [AW:0] expected_wr_ptr, expected_rd_ptr;
    reg [AW:0] wr_count, rd_count;
    reg [W-1:0] expected_rd_data;
    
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
    
    // Helper tasks
    task reset_all();
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 0;
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
            wr_count = 0;
            rd_count = 0;
            expected_rd_data = 0;
            for (int i = 0; i < DP; i++) expected_mem[i] = 0;
            @(posedge wr_clk);
            @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            // Wait for synchronization to fully settle
            repeat (5) @(posedge wr_clk);
            repeat (5) @(posedge rd_clk);
        end
    endtask
    
    task write_data(input [W-1:0] data);
        begin
            @(posedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            wr_en = 0;
            // Only update expected state if write was accepted
            if (!full) begin
                expected_mem[expected_wr_ptr[AW-1:0]] = data;
                expected_wr_ptr = expected_wr_ptr + 1;
                wr_count = wr_count + 1;
            end
        end
    endtask
    
    task read_data();
        begin
            @(posedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            rd_en = 0;
            // Only update expected state if read was accepted
            if (!empty) begin
                expected_rd_data = expected_mem[expected_rd_ptr[AW-1:0]];
                expected_rd_ptr = expected_rd_ptr + 1;
                rd_count = rd_count + 1;
            end
        end
    endtask
    
    // Calculate current occupancy
    function [AW:0] get_occupancy();
        begin
            get_occupancy = wr_count - rd_count;
        end
    endfunction
    
    task check_full();
        reg [AW:0] occ;
        begin
            occ = get_occupancy();
            if (occ >= FULL_DP) begin
                if (!full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: full not asserted when count=%0d", occ);
            end else begin
                if (full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: full asserted when count=%0d", occ);
            end
        end
    endtask
    
    task check_empty();
        reg [AW:0] occ;
        begin
            occ = get_occupancy();
            if (occ <= EMPTY_DP) begin
                if (!empty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: empty not asserted when count=%0d", occ);
            end else begin
                if (empty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: empty asserted when count=%0d", occ);
            end
        end
    endtask
    
    task check_afull();
        reg [AW:0] occ;
        begin
            occ = get_occupancy();
            // Only check guaranteed conditions: afull must be asserted when full
            if (occ >= FULL_DP) begin
                if (!afull) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull not asserted when count=%0d", occ);
            end
            // afull must be deasserted when empty
            if (occ <= EMPTY_DP) begin
                if (afull) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull asserted when count=%0d", occ);
            end
        end
    endtask
    
    task check_aempty();
        reg [AW:0] occ;
        begin
            occ = get_occupancy();
            // Only check guaranteed conditions: aempty must be asserted when empty
            if (occ <= EMPTY_DP) begin
                if (!aempty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty not asserted when count=%0d", occ);
            end
            // aempty must be deasserted when full
            if (occ >= FULL_DP) begin
                if (aempty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: aempty asserted when count=%0d", occ);
            end
        end
    endtask
    
    task check_rd_data();
        begin
            if (rd_data !== expected_rd_data) begin
                $fatal(1, "[REQ_READ] FAIL: rd_data=%0d expected=%0d", rd_data, expected_rd_data);
            end
        end
    endtask
    
    // Wait for synchronization to settle
    task wait_sync();
        begin
            repeat (5) @(posedge wr_clk);
            repeat (5) @(posedge rd_clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Test 1: Reset behavior [REQ_RESET]
        reset_all();
        wait_sync();
        if (full !== 0) $fatal(1, "[REQ_RESET] FAIL: full not deasserted after reset");
        if (empty !== 1) $fatal(1, "[REQ_RESET] FAIL: empty not asserted after reset");
        if (afull !== 0) $fatal(1, "[REQ_RESET] FAIL: afull not deasserted after reset");
        if (aempty !== 1) $fatal(1, "[REQ_RESET] FAIL: aempty not asserted after reset");
        $display("Reset test passed");
        
        // Test 2: Write operations [REQ_WRITE]
        // Write zero
        write_data(8'h00);
        wait_sync();
        check_full();
        check_empty();
        check_afull();
        check_aempty();
        $display("Write zero test passed");
        
        // Write nonzero
        write_data(8'hA5);
        wait_sync();
        check_full();
        check_empty();
        check_afull();
        check_aempty();
        $display("Write nonzero test passed");
        
        // Write disabled
        @(posedge wr_clk);
        wr_en = 0;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        if (wr_count != 2) $fatal(1, "[REQ_WRITE] FAIL: count changed with write disabled");
        $display("Write disabled test passed");
        
        // Write to fill FIFO
        write_data(8'h11);
        write_data(8'h22);
        wait_sync();
        check_full();
        check_afull();
        if (!full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: FIFO should be full");
        $display("Write last address test passed");
        
        // Test 3: Read operations [REQ_READ]
        // Read enabled
        read_data();
        wait_sync();
        check_rd_data();
        check_full();
        check_empty();
        check_afull();
        check_aempty();
        $display("Read enabled test passed");
        
        // Read disabled
        @(posedge rd_clk);
        rd_en = 0;
        @(posedge rd_clk);
        if (rd_count != 1) $fatal(1, "[REQ_READ] FAIL: count changed with read disabled");
        $display("Read disabled test passed");
        
        // Read remaining data
        read_data();
        read_data();
        read_data();
        wait_sync();
        check_empty();
        check_aempty();
        if (!empty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: FIFO should be empty");
        $display("Read all data test passed");
        
        // Test 4: Full/Empty flags [REQ_FULL_FLAGS][REQ_EMPTY_FLAGS]
        // Fill FIFO and check flags
        for (int i = 0; i < DP; i++) begin
            write_data(i);
        end
        wait_sync();
        check_full();
        check_afull();
        if (!full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: full not asserted");
        if (!afull) $fatal(1, "[REQ_FULL_FLAGS] FAIL: afull not asserted when full");
        
        // Read one to deassert full
        read_data();
        wait_sync();
        check_full();
        check_afull();
        if (full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: full not deasserted after read");
        $display("Full/Empty flags test passed");
        
        // Test 5: Clock domain synchronization [REQ_CLOCK_DOMAIN_SYNC]
        // Write and read simultaneously
        @(posedge wr_clk);
        wr_en = 1;
        wr_data = 8'h33;
        @(posedge rd_clk);
        rd_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        @(posedge rd_clk);
        rd_en = 0;
        if (!full) begin
            expected_mem[expected_wr_ptr[AW-1:0]] = 8'h33;
            expected_wr_ptr = expected_wr_ptr + 1;
            wr_count = wr_count + 1;
        end
        if (!empty) begin
            expected_rd_data = expected_mem[expected_rd_ptr[AW-1:0]];
            expected_rd_ptr = expected_rd_ptr + 1;
            rd_count = rd_count + 1;
        end
        wait_sync();
        check_rd_data();
        $display("Clock domain sync test passed");
        
        // Test 6: Pointer wraparound [REQ_POINTER_WRAPAROUND]
        // Fill and drain FIFO multiple times
        for (int cycle = 0; cycle < 3; cycle++) begin
            for (int i = 0; i < DP; i++) begin
                write_data(i + cycle*DP);
            end
            for (int i = 0; i < DP; i++) begin
                read_data();
            end
            wait_sync();
            check_empty();
            if (!empty) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: FIFO not empty after drain");
        end
        $display("Pointer wraparound test passed");
        
        // Test 7: Independent operation [REQ_INDEPENDENT_OPERATION]
        // Write only
        for (int i = 0; i < DP/2; i++) begin
            write_data(i);
        end
        wait_sync();
        check_full();
        check_empty();
        $display("Write only test passed");
        
        // Read only
        for (int i = 0; i < DP/2; i++) begin
            read_data();
        end
        wait_sync();
        check_empty();
        $display("Read only test passed");
        
        // Both enabled
        @(posedge wr_clk);
        wr_en = 1;
        wr_data = 8'h77;
        @(posedge rd_clk);
        rd_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        @(posedge rd_clk);
        rd_en = 0;
        if (!full) begin
            expected_mem[expected_wr_ptr[AW-1:0]] = 8'h77;
            expected_wr_ptr = expected_wr_ptr + 1;
            wr_count = wr_count + 1;
        end
        if (!empty) begin
            expected_rd_data = expected_mem[expected_rd_ptr[AW-1:0]];
            expected_rd_ptr = expected_rd_ptr + 1;
            rd_count = rd_count + 1;
        end
        wait_sync();
        check_rd_data();
        $display("Both enabled test passed");
        
        // Both disabled
        @(posedge wr_clk);
        wr_en = 0;
        @(posedge rd_clk);
        rd_en = 0;
        wait_sync();
        check_full();
        check_empty();
        $display("Both disabled test passed");
        
        // Final check
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: Simulation timeout");
    end
    
endmodule
