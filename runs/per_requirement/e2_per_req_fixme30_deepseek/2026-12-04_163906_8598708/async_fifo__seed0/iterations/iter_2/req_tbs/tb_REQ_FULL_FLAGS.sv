module tb_REQ_FULL_FLAGS;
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
    int afull_threshold = -1; // Calibrated threshold
    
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
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full flag mismatch: expected %0d, got %0d", expected, full);
        end
    endtask
    
    // Task: Check afull flag
    task check_afull(input bit expected);
        #1;
        if (afull !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull flag mismatch: expected %0d, got %0d", expected, afull);
        end
    endtask
    
    // Task: Wait for pointer synchronization
    task wait_sync();
        repeat (8) @(posedge wr_clk);
        repeat (8) @(posedge rd_clk);
    endtask
    
    // Task: Calibrate afull threshold
    task calibrate_afull();
        int i;
        // Fill until afull asserts
        for (i = 0; i < DP; i++) begin
            write_data(8'h00 + i);
            wait_sync();
            if (afull) begin
                afull_threshold = i + 1;
                break;
            end
        end
        if (afull_threshold == -1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull never asserted during calibration");
        end
        // Drain FIFO
        while (!empty) begin
            read_data();
            wait_sync();
        end
        wait_sync();
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        reset_fifo();
        wait_sync();
        
        // Calibrate afull threshold
        calibrate_afull();
        
        // Test 1: Empty FIFO - full and afull should be 0
        check_full(0);
        check_afull(0);
        
        // Test 2: Write up to threshold-1 - not full, not almost full
        for (int i = 0; i < afull_threshold - 1; i++) begin
            write_data(8'hA0 + i);
            wait_sync();
            check_full(0);
            check_afull(0);
        end
        
        // Test 3: Write to threshold - not full, almost full
        write_data(8'hB0);
        wait_sync();
        check_full(0);
        check_afull(1);
        
        // Test 4: Fill to full
        while (!full) begin
            write_data(8'hC0);
            wait_sync();
        end
        check_full(1);
        check_afull(1);
        
        // Test 5: Attempt write when full - should not change state
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hEE;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        wait_sync();
        check_full(1);
        check_afull(1);
        
        // Test 6: Read one to deassert full
        read_data();
        wait_sync();
        check_full(0);
        check_afull(1);
        
        // Test 7: Read until afull deasserts
        while (afull) begin
            read_data();
            wait_sync();
        end
        check_full(0);
        check_afull(0);
        
        // Test 8: Read all to empty
        while (!empty) begin
            read_data();
            wait_sync();
        end
        check_full(0);
        check_afull(0);
        
        // Test 9: Fill to full again, then read all to empty
        while (!full) begin
            write_data(8'hD0);
            wait_sync();
        end
        check_full(1);
        check_afull(1);
        
        while (!empty) begin
            read_data();
            wait_sync();
        end
        check_full(0);
        check_afull(0);
        
        // Test 10: Verify data integrity after all operations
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
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] data mismatch after full flag tests: expected A5, got %h", rd_data);
        end
        
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        if (rd_data !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] data mismatch after full flag tests: expected 5A, got %h", rd_data);
        end
        
        // Test 11: Reset clears flags
        reset_fifo();
        wait_sync();
        check_full(0);
        check_afull(0);
        
        // All tests passed
        $display("PASS: [REQ_FULL_FLAGS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] simulation timeout");
    end
    
endmodule
