`timescale 1ns/1ps

module tb_REQ_INDEPENDENT_OPERATION;
    // Parameters matching DUT defaults
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    parameter AW = 2;
    
    // DUT signals
    logic wr_clk, wr_reset_n, wr_en;
    logic [W-1:0] wr_data;
    logic full, afull;
    logic rd_clk, rd_reset_n, rd_en;
    logic empty, aempty;
    logic [W-1:0] rd_data;
    
    // Testbench control
    integer error_count = 0;
    integer test_num = 0;
    
    // Clock generation
    initial begin
        wr_clk = 0;
        forever #5 wr_clk = ~wr_clk;  // 10ns period
    end
    
    initial begin
        rd_clk = 0;
        forever #7 rd_clk = ~rd_clk;  // 14ns period (different frequency)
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
    
    // Task: Reset both domains
    task reset_dut();
        begin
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
            #1;
        end
    endtask
    
    // Task: Wait for status signals to settle after write
    task wait_write_settle();
        begin
            @(posedge wr_clk);
            #1;
        end
    endtask
    
    // Task: Wait for status signals to settle after read
    task wait_read_settle();
        begin
            @(posedge rd_clk);
            #1;
        end
    endtask
    
    // Task: Write data to FIFO
    task write_fifo(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            if (full) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write attempted when full");
            end
            wr_en = 0;
            wr_data = 0;
            // Wait for status signals to update
            wait_write_settle();
        end
    endtask
    
    // Task: Read data from FIFO
    task read_fifo(output [W-1:0] data);
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            if (empty) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read attempted when empty");
            end
            data = rd_data;
            rd_en = 0;
            // Wait for status signals to update
            wait_read_settle();
        end
    endtask
    
    // Task: Check FIFO status
    task check_status(input logic exp_full, input logic exp_empty);
        begin
            #1;
            if (full !== exp_full) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full mismatch. Expected %0d, got %0d", exp_full, full);
            end
            if (empty !== exp_empty) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty mismatch. Expected %0d, got %0d", exp_empty, empty);
            end
        end
    endtask
    
    // Test 1: Write only operation
    task test_write_only();
        logic [W-1:0] expected_data [0:DP-1];
        logic [W-1:0] read_val;
        integer i;
        begin
            test_num++;
            $display("Test %0d: Write only operation", test_num);
            reset_dut();
            
            // Check initial empty state
            check_status(0, 1);
            
            // Write DP-1 entries (leave one slot to avoid full)
            for (i = 0; i < DP-1; i++) begin
                expected_data[i] = i * 3 + 1;
                write_fifo(expected_data[i]);
                // Should not be full yet
                if (full) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO full before expected");
                end
                // Should not be empty after first write
                if (i == 0 && empty) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO still empty after write");
                end
            end
            
            // Write last entry to fill FIFO
            expected_data[DP-1] = 100;
            write_fifo(expected_data[DP-1]);
            
            // Check full condition
            check_status(1, 0);
            
            // Try to write when full - should not change data
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 200;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            wait_write_settle();
            if (!full) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not full after filling");
            end
            
            // Verify data integrity by reading all entries
            for (i = 0; i < DP; i++) begin
                read_fifo(read_val);
                if (read_val !== expected_data[i]) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data mismatch at index %0d. Expected %0d, got %0d", 
                           i, expected_data[i], read_val);
                end
            end
            
            // Check empty after reading all
            check_status(0, 1);
            $display("  Write only test passed");
        end
    endtask
    
    // Test 2: Read only operation
    task test_read_only();
        logic [W-1:0] test_data [0:DP-1];
        logic [W-1:0] read_val;
        integer i;
        begin
            test_num++;
            $display("Test %0d: Read only operation", test_num);
            reset_dut();
            
            // Fill FIFO first
            for (i = 0; i < DP; i++) begin
                test_data[i] = i * 7 + 2;
                write_fifo(test_data[i]);
            end
            
            // Check full
            check_status(1, 0);
            
            // Read all entries
            for (i = 0; i < DP; i++) begin
                read_fifo(read_val);
                if (read_val !== test_data[i]) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch at index %0d. Expected %0d, got %0d",
                           i, test_data[i], read_val);
                end
            end
            
            // Check empty
            check_status(0, 1);
            
            // Try to read when empty - should not change state
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
            wait_read_settle();
            if (!empty) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not empty after reading all");
            end
            $display("  Read only test passed");
        end
    endtask
    
    // Test 3: Both enabled (concurrent read/write)
    task test_both_enabled();
        logic [W-1:0] write_data [0:DP*2-1];
        logic [W-1:0] read_data [0:DP*2-1];
        logic [W-1:0] val;
        integer i;
        integer write_count, read_count;
        begin
            test_num++;
            $display("Test %0d: Both enabled (concurrent read/write)", test_num);
            reset_dut();
            
            // Initialize data
            for (i = 0; i < DP*2; i++) begin
                write_data[i] = i * 5 + 3;
            end
            
            // Fill FIFO halfway
            for (i = 0; i < DP/2; i++) begin
                write_fifo(write_data[i]);
            end
            
            // Concurrent read and write operations
            write_count = DP/2;
            read_count = 0;
            
            // Perform DP/2 concurrent operations
            for (i = 0; i < DP/2; i++) begin
                // Write operation
                @(negedge wr_clk);
                wr_en = 1;
                wr_data = write_data[write_count];
                @(posedge wr_clk);
                #1;
                if (full) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write failed during concurrent operation");
                end
                wr_en = 0;
                write_count++;
                wait_write_settle();
                
                // Read operation (on different clock)
                @(negedge rd_clk);
                rd_en = 1;
                @(posedge rd_clk);
                #1;
                if (empty) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read failed during concurrent operation");
                end
                read_data[read_count] = rd_data;
                rd_en = 0;
                read_count++;
                wait_read_settle();
            end
            
            // Verify read data matches expected
            for (i = 0; i < read_count; i++) begin
                if (read_data[i] !== write_data[i]) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Concurrent read data mismatch at index %0d. Expected %0d, got %0d",
                           i, write_data[i], read_data[i]);
                end
            end
            
            // Drain remaining data
            while (!empty) begin
                read_fifo(val);
                if (val !== write_data[read_count]) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Drain data mismatch. Expected %0d, got %0d",
                           write_data[read_count], val);
                end
                read_count++;
            end
            
            // Check all data accounted for
            if (read_count !== write_count) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data count mismatch. Read %0d, wrote %0d", 
                       read_count, write_count);
            end
            
            check_status(0, 1);
            $display("  Both enabled test passed");
        end
    endtask
    
    // Test 4: Both disabled
    task test_both_disabled();
        logic [W-1:0] test_data;
        logic [W-1:0] read_val;
        integer i;
        begin
            test_num++;
            $display("Test %0d: Both disabled", test_num);
            reset_dut();
            
            // Write one entry
            test_data = 42;
            write_fifo(test_data);
            
            // Disable both read and write
            wr_en = 0;
            rd_en = 0;
            
            // Wait several clock cycles
            repeat (5) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end
            #1;
            
            // Check state unchanged
            if (empty) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO became empty with both disabled");
            end
            if (full) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO became full with both disabled");
            end
            
            // Read back and verify data unchanged
            read_fifo(read_val);
            if (read_val !== test_data) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data changed with both disabled. Expected %0d, got %0d",
                       test_data, read_val);
            end
            
            // Verify FIFO is now empty
            check_status(0, 1);
            $display("  Both disabled test passed");
        end
    endtask
    
    // Test 5: Independent operation with different clock frequencies
    task test_independent_clocks();
        logic [W-1:0] write_data [0:DP-1];
        logic [W-1:0] read_data [0:DP-1];
        logic [W-1:0] val;
        integer i;
        begin
            test_num++;
            $display("Test %0d: Independent clocks (write faster than read)", test_num);
            reset_dut();
            
            // Write all data quickly (write clock is faster)
            for (i = 0; i < DP; i++) begin
                write_data[i] = i * 11 + 7;
                write_fifo(write_data[i]);
            end
            
            // Check full
            check_status(1, 0);
            
            // Read all data slowly
            for (i = 0; i < DP; i++) begin
                read_fifo(val);
                if (val !== write_data[i]) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Independent clock data mismatch at index %0d. Expected %0d, got %0d",
                           i, write_data[i], val);
                end
            end
            
            // Check empty
            check_status(0, 1);
            $display("  Independent clocks test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_INDEPENDENT_OPERATION tests");
        
        // Run all tests
        test_write_only();
        test_read_only();
        test_both_enabled();
        test_both_disabled();
        test_independent_clocks();
        
        // All tests passed
        $display("PASS: [REQ_INDEPENDENT_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Testbench timeout");
    end
    
endmodule
