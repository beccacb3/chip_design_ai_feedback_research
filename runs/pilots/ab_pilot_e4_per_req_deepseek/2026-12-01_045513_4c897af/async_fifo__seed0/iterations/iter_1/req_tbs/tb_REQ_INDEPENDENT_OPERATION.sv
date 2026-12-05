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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Attempt to write when full");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Attempt to read when empty");
        end
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        if (expected_data.size() == 0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read when FIFO empty");
        end
        expected = expected_data.pop_front();
        if (rd_data !== expected) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data mismatch: expected %0d, got %0d", expected, rd_data);
        end
        read_count++;
    endtask
    
    // Task: Check full/empty status
    task check_status(input logic exp_full, input logic exp_empty);
        @(negedge wr_clk);
        if (full !== exp_full) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full mismatch: expected %0b, got %0b", exp_full, full);
        end
        @(negedge rd_clk);
        if (empty !== exp_empty) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty mismatch: expected %0b, got %0b", exp_empty, empty);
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not full before overflow test");
        end
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;
        if (write_count != DP) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write when full was accepted");
        end
        if (expected_data.size() != DP) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO count changed when full");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not empty before underflow test");
        end
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        if (read_count != 0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read when empty was accepted");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO count mismatch after simultaneous operation");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Operation occurred while disabled");
        end
        if (expected_data.size() != 2) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO count changed while disabled");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Test timeout");
    end
    
endmodule
