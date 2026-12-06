module tb_REQ_WRITE;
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
            $fatal(1, "FAIL: [REQ_WRITE] Write attempted when full");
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
                $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after %0d writes (%s)", write_count, scenario);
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
            $fatal(1, "FAIL: [REQ_WRITE] write_zero: Expected %h, got %h", test_data, rd_data);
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
            $fatal(1, "FAIL: [REQ_WRITE] write_nonzero: Expected %h, got %h", test_data, rd_data);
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
            $fatal(1, "FAIL: [REQ_WRITE] write_disabled: Data changed when write disabled. Expected %h, got %h", test_data, read_back);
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
            $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should be full after writing all locations");
        end
        
        // Try to write when full - should be ignored
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hDE;
        @(posedge wr_clk);
        #1;
        if (!full) begin
            $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should remain full after write attempt");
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
                $fatal(1, "FAIL: [REQ_WRITE] write_last_address: Data mismatch at position %0d. Expected %h, got %h", 
                       i, expected_data[i], rd_data);
            end
            rd_en = 0;
            read_count++;
            @(negedge rd_clk);
        end
        
        // Verify FIFO is now empty
        #1;
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should be empty after reading all data");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE] Test timeout");
    end
    
endmodule
