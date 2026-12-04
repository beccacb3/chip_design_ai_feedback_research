module tb_REQ_INDEPENDENT_OPERATION;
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Attempt to write when full");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Attempt to read when empty");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full signal mismatch: expected %0d, got %0d", expected, full);
        end
    endtask
    
    // Task to check empty signal
    task check_empty(input logic expected);
        @(negedge rd_clk);
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] empty signal mismatch: expected %0d, got %0d", expected, empty);
        end
    endtask
    
    // Task to check read data
    task check_read_data(input [W-1:0] expected_data);
        @(negedge rd_clk);
        if (rd_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read data mismatch: expected %0d, got %0d", expected_data, rd_data);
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be full");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be empty");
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
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only data mismatch at index %0d: expected %0d, got %0d", i, i*2, test_data);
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
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled data mismatch at index %0d: expected %0d, got %0d", i, expected_data, test_data);
                end
            end
        end
        
        // Verify remaining data
        wait_sync();
        check_empty(0);
        read_data(test_data);
        if (test_data !== 13) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled final data mismatch: expected 13, got %0d", test_data);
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled data mismatch: expected 42, got %0d", test_data);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Test timeout");
    end
    
endmodule
