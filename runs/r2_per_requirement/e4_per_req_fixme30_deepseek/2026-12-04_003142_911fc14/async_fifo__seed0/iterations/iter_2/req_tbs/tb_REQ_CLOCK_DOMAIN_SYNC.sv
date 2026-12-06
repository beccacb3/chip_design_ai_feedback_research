module tb_REQ_CLOCK_DOMAIN_SYNC;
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
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: Read data mismatch, expected 0xAA, got 0x%02h", read_val);
        end
        expected_rd_ptr = 1;
        
        // Wait for synchronization to write domain
        wait_sync(5);
        
        // Check that write domain sees correct read pointer
        // The DUT should have synced the read pointer
        // We can verify by checking if we can write more (not full)
        if (full) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: FIFO incorrectly full after read");
        end
        
        // Test 2: read_pointer_aligned - Read pointer aligned with write domain
        $display("Testing read_pointer_aligned scenario...");
        
        // Read remaining entries to empty the FIFO
        read_data(read_val);
        if (read_val !== 8'hBB) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: Read data mismatch, expected 0xBB, got 0x%02h", read_val);
        end
        expected_rd_ptr = 2;
        
        // Wait for synchronization
        wait_sync(5);
        
        // Check empty condition
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO not empty after reads");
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
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Read data mismatch, expected 0x11, got 0x%02h", read_val);
        end
        expected_rd_ptr = 0;
        
        // Test 4: write_pointer_aligned - Write pointer aligned with read domain
        $display("Testing write_pointer_aligned scenario...");
        
        // Read all remaining entries
        read_data(read_val);
        if (read_val !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: Read data mismatch, expected 0x22, got 0x%02h", read_val);
        end
        expected_rd_ptr = 1;
        
        read_data(read_val);
        if (read_val !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: Read data mismatch, expected 0x33, got 0x%02h", read_val);
        end
        expected_rd_ptr = 2;
        
        // Wait for synchronization
        wait_sync(5);
        
        // Check empty condition
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO not empty after all reads");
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
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Full FIFO not detected");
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
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Data mismatch after full FIFO, expected 0x01, got 0x%02h", read_val);
        end
        read_data(read_val);
        if (read_val !== 8'h02) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Data mismatch after full FIFO, expected 0x02, got 0x%02h", read_val);
        end
        read_data(read_val);
        if (read_val !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Data mismatch after full FIFO, expected 0x03, got 0x%02h", read_val);
        end
        read_data(read_val);
        if (read_val !== 8'h04) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Data mismatch after full FIFO, expected 0x04, got 0x%02h", read_val);
        end
        
        // Wait for empty
        wait_sync(5);
        
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after reading all data");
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
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Wrap-around data mismatch at index %0d, expected 0x%02h, got 0x%02h", 
                       i, i[W-1:0], read_val);
            end
        end
        
        // Wait for synchronization
        wait_sync(10);
        
        // Verify FIFO is empty
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after wrap-around test");
        end
        
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Test timeout");
    end
    
endmodule
