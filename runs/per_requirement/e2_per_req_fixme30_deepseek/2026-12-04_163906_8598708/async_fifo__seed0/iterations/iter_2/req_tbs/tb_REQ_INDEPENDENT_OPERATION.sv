module tb_REQ_INDEPENDENT_OPERATION;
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
        // Wait for status signals to settle after reset
        repeat (3) @(negedge wr_clk);
        repeat (3) @(negedge rd_clk);
    endtask
    
    // Task: Wait for full signal to settle
    task wait_full_settle();
        repeat (3) @(negedge wr_clk);
    endtask
    
    // Task: Wait for empty signal to settle
    task wait_empty_settle();
        repeat (3) @(negedge rd_clk);
    endtask
    
    // Task: Write data with proper full check
    task write_data(input [W-1:0] data);
        // Wait for full to settle
        wait_full_settle();
        
        // Check full at the same time we'll assert wr_en
        @(negedge wr_clk);
        if (full) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO full, cannot write");
        end
        
        // Assert write on this negedge
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 0;
        
        // Wait for full status to update
        wait_full_settle();
    endtask
    
    // Task: Read data with proper empty check
    task read_data_check(input [W-1:0] expected);
        logic [W-1:0] read_val;
        
        // Wait for empty to settle
        wait_empty_settle();
        
        // Check empty at the same time we'll assert rd_en
        @(negedge rd_clk);
        if (empty) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO empty, cannot read");
        end
        
        // Assert read on this negedge
        rd_en = 1;
        @(posedge rd_clk);
        @(negedge rd_clk);
        rd_en = 0;
        read_val = rd_data;
        
        if (read_val !== expected) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch: expected %0d, got %0d", expected, read_val);
        end
        
        // Wait for empty status to update
        wait_empty_settle();
    endtask
    
    // Task: Check full/empty status
    task check_status(input logic exp_full, input logic exp_empty);
        @(negedge wr_clk);
        if (full !== exp_full) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full status mismatch: expected %0b, got %0b", exp_full, full);
        end
        @(negedge rd_clk);
        if (empty !== exp_empty) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty status mismatch: expected %0b, got %0b", exp_empty, empty);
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
        wait_full_settle();
        @(negedge wr_clk);
        if (full) begin
            wr_en = 1;
            wr_data = 8'hFF;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;
            wr_data = 0;
        end else begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Expected full before write attempt");
        end
        
        // Verify still full
        check_status(1, 0);
        
        $display("write_only test completed");
    endtask
    
    // Test 2: Read only operation
    task test_read_only();
        $display("Starting read_only test");
        reset_dut();
        
        // Try reading when empty - should be ignored
        wait_empty_settle();
        @(negedge rd_clk);
        if (empty) begin
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;
        end else begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Expected empty before read attempt");
        end
        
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
        wait_full_settle();
        wait_empty_settle();
        @(negedge wr_clk);
        @(negedge rd_clk);
        if (!full && !empty) begin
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
        end else begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Unexpected full/empty state for simultaneous operation");
        end
        
        // Check read data
        if (rd_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Simultaneous read mismatch: expected %0d, got %0d", expected_data, rd_data);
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
        wait_full_settle();
        wait_empty_settle();
        @(negedge rd_clk);
        if (!empty) begin
            rd_en = 1;
            @(negedge wr_clk);
            if (!full) begin
                wr_en = 1;
                wr_data = 300;
            end else begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Unexpected full state for write");
            end
            @(posedge rd_clk);
            @(posedge wr_clk);
            @(negedge rd_clk);
            @(negedge wr_clk);
            rd_en = 0;
            wr_en = 0;
            wr_data = 0;
        end else begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Unexpected empty state for read");
        end
        
        // Check read data
        if (rd_data !== 100) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Independent rate read mismatch: expected 100, got %0d", rd_data);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Testbench timeout");
    end
    
endmodule
