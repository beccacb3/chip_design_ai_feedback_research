module tb_REQ_READ;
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
                $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %0d, got %0d", expected, rd_data);
            end
            expected_count = expected_count - 1;
        end
    endtask
    
    // Task to check empty condition
    task check_empty(input expected_empty);
        begin
            @(negedge rd_clk);
            if (empty !== expected_empty) begin
                $fatal(1, "FAIL: [REQ_READ] Empty signal mismatch: expected %0b, got %0b", expected_empty, empty);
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
        if (rd_data !== 0) begin
            $fatal(1, "FAIL: [REQ_READ] Read disabled should not change data");
        end
        check_empty(1);
        
        // Test 2: Write data and read_enabled
        write_fifo(8'hA5);
        write_fifo(8'h5A);
        write_fifo(8'hFF);
        write_fifo(8'h00);
        
        // Check full condition
        @(negedge wr_clk);
        if (!full) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should be full after 4 writes");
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
        
        // Test 7: Read when empty (read_disabled)
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        if (rd_data !== 0) begin
            $fatal(1, "FAIL: [REQ_READ] Read from empty FIFO should return 0");
        end
        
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
            $fatal(1, "FAIL: [REQ_READ] FIFO should be full");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_READ] Testbench timeout");
    end
    
endmodule
