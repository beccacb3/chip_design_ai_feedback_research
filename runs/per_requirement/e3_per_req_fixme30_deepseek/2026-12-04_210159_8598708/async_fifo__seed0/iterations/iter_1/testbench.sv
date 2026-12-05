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
    
    // Task to wait for synchronization
    task wait_sync;
        input integer cycles;
        begin
            repeat (cycles) @(posedge wr_clk);
            repeat (cycles) @(posedge rd_clk);
        end
    endtask
    
    // Task to check reset state
    task check_reset_state;
        input string test_name;
        begin
            // Wait for full synchronization
            wait_sync(15);
            
            // Check flags
            if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - full not deasserted", test_name); end
            if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - empty not asserted", test_name); end
            if (afull !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - afull not deasserted", test_name); end
            if (aempty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - aempty not asserted", test_name); end
        end
    endtask
    
    // Test control
    initial begin
        integer i;
        
        // Initialize inputs
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Wait for clocks to start
        @(posedge wr_clk);
        @(posedge rd_clk);
        
        // Test 1: Write reset only
        $display("Test 1: Write reset only");
        wr_reset_n = 0;
        rd_reset_n = 1;
        
        // Check reset state after synchronization
        check_reset_state("write reset only");
        
        // Try writing while in reset
        wr_en = 1;
        wr_data = 8'hAA;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Check still empty after write attempt during reset
        wait_sync(15);
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] write occurred during write reset"); end
        
        // Test 2: Read reset only
        $display("Test 2: Read reset only");
        wr_reset_n = 1;
        rd_reset_n = 0;
        
        // Check reset state after synchronization
        check_reset_state("read reset only");
        
        // Try reading while in reset
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        // Check still empty after read attempt during reset
        wait_sync(15);
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read occurred during read reset"); end
        
        // Test 3: Both resets released
        $display("Test 3: Both resets released");
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        // Check initial state after reset release
        check_reset_state("reset release");
        
        // Write one entry
        wr_en = 1;
        wr_data = 8'h55;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Wait for synchronization
        wait_sync(15);
        
        // Check FIFO is not empty after write
        if (empty !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO still empty after write post-reset"); end
        
        // Read the entry
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        // Check data
        if (rd_data !== 8'h55) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Read data mismatch after reset release"); end
        
        // Wait for synchronization
        wait_sync(15);
        
        // Check FIFO is empty again
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after read post-reset"); end
        
        // Test 4: Reset during operation
        $display("Test 4: Reset during operation");
        
        // Fill FIFO with some data
        for (i = 0; i < 3; i = i + 1) begin
            @(posedge wr_clk);
            wr_en = 1;
            wr_data = i;
            @(posedge wr_clk);
            wr_en = 0;
        end
        
        // Wait for synchronization
        wait_sync(15);
        
        // Check FIFO has data
        if (empty !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO empty after writes"); end
        
        // Assert write reset
        wr_reset_n = 0;
        check_reset_state("write reset during operation");
        
        // Release write reset
        wr_reset_n = 1;
        wait_sync(15);
        
        // Check FIFO is empty after reset
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after write reset during operation"); end
        
        // Test 5: Read reset during operation
        $display("Test 5: Read reset during operation");
        
        // Write some data
        for (i = 0; i < 2; i = i + 1) begin
            @(posedge wr_clk);
            wr_en = 1;
            wr_data = 8'h10 + i;
            @(posedge wr_clk);
            wr_en = 0;
        end
        
        // Wait for synchronization
        wait_sync(15);
        
        // Assert read reset
        rd_reset_n = 0;
        check_reset_state("read reset during operation");
        
        // Release read reset
        rd_reset_n = 1;
        wait_sync(15);
        
        // Check FIFO is empty after read reset
        if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after read reset during operation"); end
        
        // Test 6: Both resets asserted simultaneously
        $display("Test 6: Both resets asserted simultaneously");
        wr_reset_n = 0;
        rd_reset_n = 0;
        
        // Check reset state
        check_reset_state("both resets");
        
        // Release both resets
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        wait_sync(15);
        
        // Verify normal operation works after both resets
        wr_en = 1;
        wr_data = 8'h77;
        @(posedge wr_clk);
        wr_en = 0;
        
        wait_sync(15);
        
        if (empty !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO not operational after both resets released"); end
        
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        if (rd_data !== 8'h77) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Data mismatch after both resets released"); end
        
        // All tests passed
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
    
    // Task to wait for write pointer synchronization to read domain
    task wait_for_write_sync();
        repeat (4) @(posedge rd_clk);
    endtask
    
    // Task to perform a write operation
    task do_write(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        #1;
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Write attempted when full"); end
        end
        // Store expected data
        expected_data[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        write_count++;
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 0;
    endtask
    
    // Task to read and verify data
    task read_and_check(input [W-1:0] expected, input string scenario);
        // Wait for write pointer to sync to read domain
        wait_for_write_sync();
        
        // Wait until FIFO is not empty
        wait (!empty);
        
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        if (rd_data !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: Expected %h, got %h", scenario, expected, rd_data); end
        end
        rd_en = 0;
        read_count++;
        @(negedge rd_clk);
    endtask
    
    // Test 1: Write zero value
    task test_write_zero();
        logic [W-1:0] test_data = 8'h00;
        $display("Testing write_zero...");
        do_write(test_data);
        read_and_check(test_data, "write_zero");
    endtask
    
    // Test 2: Write non-zero value
    task test_write_nonzero();
        logic [W-1:0] test_data = 8'hA5;
        $display("Testing write_nonzero...");
        do_write(test_data);
        read_and_check(test_data, "write_nonzero");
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
        wr_data = 0;
        
        // Read back - should still get the original data
        read_and_check(test_data, "write_disabled");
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should be full after writing all locations"); end
        end
        
        // Try to write when full - should be ignored
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hDE;
        @(posedge wr_clk);
        #1;
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should remain full after write attempt"); end
        end
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 0;
        
        // Read back all data to verify correct values were stored
        for (int i = 0; i < DP; i++) begin
            read_and_check(expected_data[i], $sformatf("write_last_address pos %0d", i));
        end
        
        // Verify FIFO is now empty
        #1;
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should be empty after reading all data"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Test timeout"); end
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
    
    // Signals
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
    logic reset_done = 0;
    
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
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;
    
    // Task to wait for clock edge
    task wait_wr_clk;
        @(posedge wr_clk);
        #1;
    endtask
    
    task wait_rd_clk;
        @(posedge rd_clk);
        #1;
    endtask
    
    // Task to write data
    task write_data(input [W-1:0] data);
        wr_en = 1;
        wr_data = data;
        wait_wr_clk();
        wr_en = 0;
        #1;
    endtask
    
    // Task to read data
    task read_data;
        rd_en = 1;
        wait_rd_clk();
        rd_en = 0;
        #1;
    endtask
    
    // Task to check empty flag
    task check_empty(input expected, input string msg);
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s - empty=%0b expected=%0b", msg, empty, expected); end
        end
    endtask
    
    // Task to check aempty flag
    task check_aempty(input expected, input string msg);
        if (aempty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s - aempty=%0b expected=%0b", msg, aempty, expected); end
        end
    endtask
    
    // Reset sequence
    initial begin
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat(5) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        wr_reset_n = 1;
        rd_reset_n = 1;
        #1;
        reset_done = 1;
    end
    
    // Main test sequence
    initial begin
        // Wait for reset to complete
        wait (reset_done == 1);
        #10;
        
        // Test 1: empty_asserted - After reset, FIFO should be empty
        check_empty(1, "empty should be asserted after reset");
        check_aempty(1, "aempty should be asserted after reset");
        
        // Test 2: empty_deasserted - Write one data, empty should deassert
        write_data(8'hAA);
        #10;
        check_empty(0, "empty should deassert after first write");
        check_aempty(1, "aempty should still be asserted with 1 entry");
        
        // Test 3: almost_empty - Write one more, aempty should deassert
        write_data(8'hBB);
        #10;
        check_empty(0, "empty should remain deasserted");
        check_aempty(0, "aempty should deassert with 2 entries");
        
        // Test 4: Read one data, aempty should assert again
        read_data();
        #10;
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        // Test 5: Read last data, empty should assert
        read_data();
        #10;
        check_empty(1, "empty should assert after reading last entry");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 6: Write and read simultaneously to verify flags update correctly
        // Write 2 entries
        write_data(8'h11);
        write_data(8'h22);
        #10;
        check_empty(0, "empty should deassert after writes");
        check_aempty(0, "aempty should deassert with 2 entries");
        
        // Read 1 entry
        read_data();
        #10;
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        // Read last entry
        read_data();
        #10;
        check_empty(1, "empty should assert after reading all entries");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 7: Fill FIFO to verify empty stays deasserted
        for (int i = 0; i < DP; i++) begin
            write_data(i);
        end
        #10;
        check_empty(0, "empty should deassert when FIFO has entries");
        check_aempty(0, "aempty should deassert when FIFO has 4 entries");
        
        // Test 8: Read all entries, verify empty asserts at end
        for (int i = 0; i < DP; i++) begin
            read_data();
            #5;
        end
        #10;
        check_empty(1, "empty should assert after reading all entries");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 9: Verify flags with alternating write/read
        write_data(8'h33);
        #5;
        read_data();
        #10;
        check_empty(1, "empty should assert after write then read");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 10: Write multiple, read one, verify aempty behavior
        write_data(8'h44);
        write_data(8'h55);
        write_data(8'h66);
        #10;
        check_empty(0, "empty should deassert with 3 entries");
        check_aempty(0, "aempty should deassert with 3 entries");
        
        read_data();
        #10;
        check_empty(0, "empty should remain deasserted with 2 entries");
        check_aempty(0, "aempty should remain deasserted with 2 entries");
        
        read_data();
        #10;
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        read_data();
        #10;
        check_empty(1, "empty should assert with 0 entries");
        check_aempty(1, "aempty should assert with 0 entries");
        
        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_POINTER_WRAPAROUND =====
module tb_REQ_POINTER_WRAPAROUND;
    reg __req_done = 1'b0;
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
    
    // Test variables
    integer i;
    reg [AW:0] expected_count;
    reg [W-1:0] expected_data [0:DP-1];
    reg [W-1:0] read_data_tmp;
    reg [AW:0] wr_ptr_bin, rd_ptr_bin;
    reg [AW:0] wr_ptr_gray, rd_ptr_gray;
    reg [AW:0] wr_ptr_bin_from_gray, rd_ptr_bin_from_gray;
    
    // Gray code conversion functions
    function [AW:0] bin2gray;
        input [AW:0] bin;
        bin2gray = bin ^ (bin >> 1);
    endfunction
    
    function [AW:0] gray2bin;
        input [AW:0] gray;
        integer j;
        reg [AW:0] temp;
        begin
            temp = gray;
            for (j = AW-1; j >= 0; j = j - 1) begin
                temp[j] = temp[j+1] ^ temp[j];
            end
            gray2bin = temp;
        end
    endfunction
    
    // Task to check gray code conversion
    task check_gray_conversion;
        input [AW:0] bin_value;
        input string scenario;
        reg [AW:0] gray_value;
        reg [AW:0] bin_back;
        begin
            gray_value = bin2gray(bin_value);
            bin_back = gray2bin(gray_value);
            if (bin_back !== bin_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Gray code round-trip failed for %s: bin=%0d, gray=%0d, back=%0d", 
                       scenario, bin_value, gray_value, bin_back); end
            end
            // Check only one bit changes between consecutive values
            if (bin_value > 0) begin
                if ($countones(bin2gray(bin_value) ^ bin2gray(bin_value-1)) != 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Gray code transition error for %s at value %0d", 
                           scenario, bin_value); end
                end
            end
        end
    endtask
    
    // Task to write data
    task write_data;
        input [W-1:0] data;
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Write when full"); end
            end
        end
    endtask
    
    // Task to read data
    task read_fifo;
        output [W-1:0] data;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
            if (empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read when empty"); end
            end
            data = rd_data;
        end
    endtask
    
    // Task to reset FIFO
    task reset_fifo;
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            repeat (5) @(posedge wr_clk);
            repeat (5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            repeat (2) @(posedge wr_clk);
            repeat (2) @(posedge rd_clk);
            #1;
        end
    endtask
    
    // Test scenario: write_count_normal
    task test_write_count_normal;
        begin
            $display("Testing write_count_normal...");
            reset_fifo();
            
            // Write DP-1 entries (not full)
            for (i = 0; i < DP-1; i = i + 1) begin
                expected_data[i] = i * 3 + 1;
                write_data(expected_data[i]);
                #1;
            end
            
            // Check full/empty status
            if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be full after %0d writes", DP-1); end
            if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be empty after %0d writes", DP-1); end
            
            // Check gray code conversion for write pointer
            wr_ptr_bin = DP-1;
            check_gray_conversion(wr_ptr_bin, "write_count_normal");
            
            // Read back all data
            for (i = 0; i < DP-1; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp); end
                end
            end
            
            if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data"); end
        end
    endtask
    
    // Test scenario: write_count_wrapped
    task test_write_count_wrapped;
        begin
            $display("Testing write_count_wrapped...");
            reset_fifo();
            
            // Fill FIFO completely
            for (i = 0; i < DP; i = i + 1) begin
                expected_data[i] = i * 7 + 2;
                write_data(expected_data[i]);
                #1;
            end
            
            if (!full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after %0d writes", DP); end
            
            // Read 2 entries to create space
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] First read data mismatch"); end
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Second read data mismatch"); end
            end
            
            // Write 2 more entries (wraps around)
            expected_data[0] = 100;
            expected_data[1] = 101;
            write_data(expected_data[0]);
            #1;
            write_data(expected_data[1]);
            #1;
            
            // Check gray code conversion for wrapped write pointer
            wr_ptr_bin = 2; // After wrapping, write pointer should be at 2
            check_gray_conversion(wr_ptr_bin, "write_count_wrapped");
            
            // Read all data and verify
            for (i = 2; i < DP; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp); end
                end
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Wrapped data mismatch at read 0: expected %0d, got %0d", 
                       expected_data[0], read_data_tmp); end
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Wrapped data mismatch at read 1: expected %0d, got %0d", 
                       expected_data[1], read_data_tmp); end
            end
            
            if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all wrapped data"); end
        end
    endtask
    
    // Test scenario: read_count_normal
    task test_read_count_normal;
        begin
            $display("Testing read_count_normal...");
            reset_fifo();
            
            // Write some data
            for (i = 0; i < DP; i = i + 1) begin
                expected_data[i] = i * 5 + 3;
                write_data(expected_data[i]);
                #1;
            end
            
            // Read 2 entries
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at position 0"); end
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at position 1"); end
            end
            
            // Check gray code conversion for read pointer
            rd_ptr_bin = 2;
            check_gray_conversion(rd_ptr_bin, "read_count_normal");
            
            // Read remaining data
            for (i = 2; i < DP; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp); end
                end
            end
            
            if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data"); end
        end
    endtask
    
    // Test scenario: read_count_wrapped
    task test_read_count_wrapped;
        begin
            $display("Testing read_count_wrapped...");
            reset_fifo();
            
            // Fill FIFO
            for (i = 0; i < DP; i = i + 1) begin
                expected_data[i] = i * 11 + 4;
                write_data(expected_data[i]);
                #1;
            end
            
            // Read all data (read pointer wraps)
            for (i = 0; i < DP; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp); end
                end
            end
            
            // Check gray code conversion for wrapped read pointer
            rd_ptr_bin = 0; // After reading all, read pointer should be back at 0
            check_gray_conversion(rd_ptr_bin, "read_count_wrapped");
            
            if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data"); end
            
            // Write new data and verify read pointer works after wrap
            expected_data[0] = 200;
            write_data(expected_data[0]);
            #1;
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch after read pointer wrap"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Run all test scenarios
        test_write_count_normal();
        test_write_count_wrapped();
        test_read_count_normal();
        test_read_count_wrapped();
        
        // All tests passed
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_INDEPENDENT_OPERATION =====
module tb_REQ_INDEPENDENT_OPERATION;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write attempted when full"); end
            end
            wr_en = 0;
            wr_data = 0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read attempted when empty"); end
            end
            data = rd_data;
            rd_en = 0;
        end
    endtask
    
    // Task: Check FIFO status
    task check_status(input logic exp_full, input logic exp_empty);
        begin
            #1;
            if (full !== exp_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full mismatch. Expected %0d, got %0d", exp_full, full); end
            end
            if (empty !== exp_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty mismatch. Expected %0d, got %0d", exp_empty, empty); end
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
                #1;
                // Should not be full yet
                if (full) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO full before expected"); end
                end
                // Should not be empty after first write
                if (i == 0 && empty) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO still empty after write"); end
                end
            end
            
            // Write last entry to fill FIFO
            expected_data[DP-1] = 100;
            write_fifo(expected_data[DP-1]);
            #1;
            
            // Check full condition
            check_status(1, 0);
            
            // Try to write when full - should not change data
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 200;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            if (!full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not full after filling"); end
            end
            
            // Verify data integrity by reading all entries
            for (i = 0; i < DP; i++) begin
                read_fifo(read_val);
                if (read_val !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data mismatch at index %0d. Expected %0d, got %0d", 
                           i, expected_data[i], read_val); end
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
            #1;
            
            // Check full
            check_status(1, 0);
            
            // Read all entries
            for (i = 0; i < DP; i++) begin
                read_fifo(read_val);
                if (read_val !== test_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch at index %0d. Expected %0d, got %0d",
                           i, test_data[i], read_val); end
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
            if (!empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO not empty after reading all"); end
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
            #1;
            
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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write failed during concurrent operation"); end
                end
                wr_en = 0;
                write_count++;
                
                // Read operation (on different clock)
                @(negedge rd_clk);
                rd_en = 1;
                @(posedge rd_clk);
                #1;
                if (empty) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read failed during concurrent operation"); end
                end
                read_data[read_count] = rd_data;
                rd_en = 0;
                read_count++;
            end
            
            // Verify read data matches expected
            for (i = 0; i < read_count; i++) begin
                if (read_data[i] !== write_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Concurrent read data mismatch at index %0d. Expected %0d, got %0d",
                           i, write_data[i], read_data[i]); end
                end
            end
            
            // Drain remaining data
            while (!empty) begin
                read_fifo(val);
                if (val !== write_data[read_count]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Drain data mismatch. Expected %0d, got %0d",
                           write_data[read_count], val); end
                end
                read_count++;
            end
            
            // Check all data accounted for
            if (read_count !== write_count) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data count mismatch. Read %0d, wrote %0d", 
                       read_count, write_count); end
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
            #1;
            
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO became empty with both disabled"); end
            end
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO became full with both disabled"); end
            end
            
            // Read back and verify data unchanged
            read_fifo(read_val);
            if (read_val !== test_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Data changed with both disabled. Expected %0d, got %0d",
                       test_data, read_val); end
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
            #1;
            
            // Check full
            check_status(1, 0);
            
            // Read all data slowly
            for (i = 0; i < DP; i++) begin
                read_fifo(val);
                if (val !== write_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Independent clock data mismatch at index %0d. Expected %0d, got %0d",
                           i, write_data[i], val); end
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
    tb_REQ_EMPTY_FLAGS u_REQ_EMPTY_FLAGS();
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();
    tb_REQ_INDEPENDENT_OPERATION u_REQ_INDEPENDENT_OPERATION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE.__req_done && u_REQ_EMPTY_FLAGS.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done && u_REQ_INDEPENDENT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
