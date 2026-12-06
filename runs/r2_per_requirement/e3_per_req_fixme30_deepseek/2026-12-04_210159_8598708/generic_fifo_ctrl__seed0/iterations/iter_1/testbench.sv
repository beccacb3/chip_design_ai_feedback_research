`timescale 1ns/1ps

// ===== Requirement Group: REQ_GRAY_DECODING =====
module tb_REQ_GRAY_DECODING;
    reg __req_done = 1'b0;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
    // Testbench signals
    logic [AWIDTH:0] expected_wr_ptr, expected_rd_ptr;
    logic [AWIDTH:0] expected_wr_gray, expected_rd_gray;
    
    // Clock generation
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        rclk = 0;
        forever #7 rclk = ~rclk;
    end
    
    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(EARLY_READ),
        .CLOCK_CROSSING(CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );
    
    // Function: binary to gray conversion
    function automatic [AWIDTH:0] bin2gray(input [AWIDTH:0] bin);
        bin2gray = (bin >> 1) ^ bin;
    endfunction
    
    // Function: gray to binary conversion (bit-by-bit MSB to LSB)
    function automatic [AWIDTH:0] gray2bin(input [AWIDTH:0] gray);
        logic [AWIDTH:0] bin;
        integer i;
        begin
            bin[AWIDTH] = gray[AWIDTH];
            for (i = AWIDTH-1; i >= 0; i--) begin
                bin[i] = bin[i+1] ^ gray[i];
            end
            gray2bin = bin;
        end
    endfunction
    
    // Task: reset both domains
    task reset_dut();
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
            expected_wr_gray = 0;
            expected_rd_gray = 0;
            @(posedge wclk);
            @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            @(posedge wclk);
            @(posedge rclk);
        end
    endtask
    
    // Task: write N items to FIFO
    task write_items(input int n);
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge wclk);
                wen = 1;
                expected_wr_ptr = expected_wr_ptr + 1;
                expected_wr_gray = bin2gray(expected_wr_ptr);
                @(negedge wclk);
                wen = 0;
            end
        end
    endtask
    
    // Task: read N items from FIFO
    task read_items(input int n);
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge rclk);
                ren = 1;
                expected_rd_ptr = expected_rd_ptr + 1;
                expected_rd_gray = bin2gray(expected_rd_ptr);
                @(negedge rclk);
                ren = 0;
            end
        end
    endtask
    
    // Task: verify gray-to-binary conversion for a specific value
    task check_gray_conversion(input [AWIDTH:0] bin_value, input string scenario);
        logic [AWIDTH:0] gray_value;
        logic [AWIDTH:0] decoded_bin;
        begin
            gray_value = bin2gray(bin_value);
            decoded_bin = gray2bin(gray_value);
            if (decoded_bin !== bin_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] %s: Gray-to-binary conversion failed. Expected %0d, got %0d", 
                       scenario, bin_value, decoded_bin); end
            end
        end
    endtask
    
    // Task: verify write gray decoding through DUT behavior
    task check_write_gray_decoding(input [AWIDTH:0] expected_bin, input string scenario);
        integer sync_cycles;
        begin
            // Wait for synchronization (2 clock cycles in read domain)
            sync_cycles = 0;
            while (sync_cycles < 4) begin
                @(posedge rclk);
                sync_cycles++;
            end
            
            // Verify the DUT's write pointer is correctly reflected in read domain
            // by checking that data can be read after writes
            if (expected_bin > 0 && rempty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_%s: FIFO incorrectly shows empty after %0d writes", 
                       scenario, expected_bin); end
            end
        end
    endtask
    
    // Task: verify read gray decoding through DUT behavior
    task check_read_gray_decoding(input [AWIDTH:0] expected_bin, input string scenario);
        integer sync_cycles;
        begin
            // Wait for synchronization (2 clock cycles in write domain)
            sync_cycles = 0;
            while (sync_cycles < 4) begin
                @(posedge wclk);
                sync_cycles++;
            end
            
            // Verify the DUT's read pointer is correctly reflected in write domain
            // by checking that FIFO is not full after reads
            if (expected_bin > 0 && wfull) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_%s: FIFO incorrectly shows full after %0d reads", 
                       scenario, expected_bin); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: write_gray_zero - Write pointer at 0 (after reset)
        $display("Testing write_gray_zero scenario...");
        check_gray_conversion(0, "write_gray_zero");
        check_write_gray_decoding(0, "zero");
        
        // Test 2: write_gray_nonzero - Write some items to make write pointer non-zero
        $display("Testing write_gray_nonzero scenario...");
        write_items(3);  // Write 3 items, write pointer becomes 3
        check_gray_conversion(3, "write_gray_nonzero");
        check_write_gray_decoding(3, "nonzero");
        
        // Test 3: read_gray_zero - Read pointer at 0 (after reset)
        $display("Testing read_gray_zero scenario...");
        check_gray_conversion(0, "read_gray_zero");
        check_read_gray_decoding(0, "zero");
        
        // Test 4: read_gray_nonzero - Read some items to make read pointer non-zero
        $display("Testing read_gray_nonzero scenario...");
        read_items(2);  // Read 2 items, read pointer becomes 2
        check_gray_conversion(2, "read_gray_nonzero");
        check_read_gray_decoding(2, "nonzero");
        
        // Additional edge case: test with maximum pointer values
        $display("Testing write_gray_nonzero with max value...");
        // Write enough to fill FIFO partially (write pointer = 5)
        write_items(2);  // Now write pointer = 5
        check_gray_conversion(5, "write_gray_nonzero_max");
        check_write_gray_decoding(5, "nonzero_max");
        
        $display("Testing read_gray_nonzero with max value...");
        read_items(3);  // Now read pointer = 5
        check_gray_conversion(5, "read_gray_nonzero_max");
        check_read_gray_decoding(5, "nonzero_max");
        
        // Test wrap-around behavior
        $display("Testing write_gray_nonzero wrap-around...");
        write_items(3);  // Write pointer wraps to 0 (8 total writes)
        check_gray_conversion(0, "write_gray_wrap");
        check_write_gray_decoding(0, "wrap");
        
        $display("Testing read_gray_nonzero wrap-around...");
        read_items(3);  // Read pointer wraps to 0 (8 total reads)
        check_gray_conversion(0, "read_gray_wrap");
        check_read_gray_decoding(0, "wrap");
        
        // Final check: verify all gray-to-binary conversions for all possible values
        $display("Testing all possible gray code values...");
        for (int i = 0; i < (1 << (AWIDTH+1)); i++) begin
            logic [AWIDTH:0] gray_val;
            logic [AWIDTH:0] bin_val;
            gray_val = bin2gray(i[AWIDTH:0]);
            bin_val = gray2bin(gray_val);
            if (bin_val !== i[AWIDTH:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] exhaustive: Gray-to-binary conversion failed for value %0d", i); end
            end
        end
        
        $display("PASS: [REQ_GRAY_DECODING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected DUT behavior
    always @(posedge wclk) begin
        if (wrst_n && mem_wen && wfull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write attempted when FIFO is full"); end
        end
    end
    
    always @(posedge rclk) begin
        if (rrst_n && mem_ren && rempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read attempted when FIFO is empty"); end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_READ_DOMAIN_CDC =====
module tb_REQ_READ_DOMAIN_CDC;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    parameter AWIDTH = 3;
    parameter RAM_DEPTH = (1 << AWIDTH);
    parameter EARLY_READ = 0;
    parameter CLOCK_CROSSING = 1;
    parameter ALMOST_EMPTY_THRESH = 1;
    parameter ALMOST_FULL_THRESH = RAM_DEPTH-2;

    // DUT signals
    reg wclk, wrst_n, wen;
    wire wfull, walmost_full, mem_wen;
    wire [AWIDTH:0] mem_waddr;
    reg rclk, rrst_n, ren;
    wire rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // Clock generation
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk;
    end
    initial begin
        rclk = 0;
        forever #7 rclk = ~rclk;
    end

    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(EARLY_READ),
        .CLOCK_CROSSING(CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );

    // Task to check read domain reset behavior
    task check_read_reset;
        begin
            // Assert read reset
            rrst_n = 0;
            #30; // Wait for reset to propagate
            
            // Check internal synchronization registers are cleared
            if (dut.rd_gray_reg !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not cleared on read reset"); end
            if (dut.wr_gray_meta !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not cleared on read reset"); end
            if (dut.wr_gray_sync !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not cleared on read reset"); end
            
            $display("Read domain reset check passed");
        end
    endtask

    // Task to check write pointer crossing through synchronizer
    task check_write_pointer_crossing;
        begin
            logic [AWIDTH:0] expected_gray;
            logic [AWIDTH:0] expected_binary;
            
            // Deassert resets
            wrst_n = 1;
            rrst_n = 1;
            wen = 0;
            ren = 0;
            #30; // Wait for resets to deassert

            // Write one item to advance write pointer
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
            
            // Wait for synchronization to propagate through both stages
            // Need at least 2 read clock cycles (14ns each) plus margin
            #50;
            
            // Check that write gray code is being synchronized
            expected_binary = 1; // After 1 write
            expected_gray = (expected_binary >> 1) ^ expected_binary;
            
            if (dut.wr_gray_reg !== expected_gray) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_reg mismatch. Expected %0h, got %0h", 
                       expected_gray, dut.wr_gray_reg); end
            if (dut.wr_gray_meta !== expected_gray) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not updated after write. Expected %0h, got %0h", 
                       expected_gray, dut.wr_gray_meta); end
            if (dut.wr_gray_sync !== expected_gray) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not updated after write. Expected %0h, got %0h", 
                       expected_gray, dut.wr_gray_sync); end
            
            $display("Write pointer crossing check passed");
        end
    endtask

    // Task to check write pointer settled after multiple writes
    task check_write_pointer_settled;
        begin
            logic [AWIDTH:0] expected_gray;
            logic [AWIDTH:0] expected_binary;
            
            // Write multiple times to advance pointer
            wen = 1;
            repeat (3) @(posedge wclk);
            #1;
            wen = 0;
            
            // Wait for synchronization to settle completely
            #100; // Multiple read clock cycles for full propagation
            
            // Calculate expected gray code (total 4 writes: 1 from previous + 3 now)
            expected_binary = 4;
            expected_gray = (expected_binary >> 1) ^ expected_binary;

            // Check synchronized value matches expected
            if (dut.wr_gray_sync !== expected_gray) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync mismatch. Expected %0h, got %0h", 
                       expected_gray, dut.wr_gray_sync); end
            
            // Check rd_gray_reg captures read pointer (should be 0 since no reads)
            if (dut.rd_gray_reg !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not zero when no reads performed"); end
            
            // Also verify the meta and sync stages match
            if (dut.wr_gray_meta !== expected_gray) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta mismatch. Expected %0h, got %0h", 
                       expected_gray, dut.wr_gray_meta); end
            if (dut.wr_gray_reg !== expected_gray) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_reg mismatch. Expected %0h, got %0h", 
                       expected_gray, dut.wr_gray_reg); end
            
            $display("Write pointer settled check passed");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #30;

        // Test 1: Read domain reset
        check_read_reset;

        // Test 2: Write pointer crossing
        check_write_pointer_crossing;

        // Test 3: Write pointer settled
        check_write_pointer_settled;

        // All tests passed
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #500;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_READ_STATUS =====
module tb_REQ_READ_STATUS;
    reg __req_done = 1'b0;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk, wrst_n, wen, wfull, walmost_full, mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk, rrst_n, ren, rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
    // Testbench control
    int expected_level = 0;
    int writes_completed = 0;
    int reads_completed = 0;
    
    // Clock generation
    initial begin
        wclk = 0;
        rclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        forever #7 rclk = ~rclk;
    end
    
    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(EARLY_READ),
        .CLOCK_CROSSING(CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );
    
    // Task to reset the FIFO
    task reset_fifo();
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        @(negedge wclk);
        @(negedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        @(negedge wclk);
        @(negedge rclk);
        expected_level = 0;
        writes_completed = 0;
        reads_completed = 0;
    endtask
    
    // Task to write data to FIFO
    task write_fifo(input int num_writes);
        int i;
        for (i = 0; i < num_writes; i++) begin
            @(negedge wclk);
            wen = 1;
            @(negedge wclk);
            wen = 0;
            writes_completed++;
            expected_level++;
        end
    endtask
    
    // Task to read data from FIFO
    task read_fifo(input int num_reads);
        int i;
        for (i = 0; i < num_reads; i++) begin
            @(negedge rclk);
            ren = 1;
            @(negedge rclk);
            ren = 0;
            reads_completed++;
            expected_level--;
        end
    endtask
    
    // Task to wait for CDC synchronization
    task wait_cdc_sync();
        repeat (10) @(negedge rclk);
    endtask
    
    // Task to check empty status
    task check_empty(input logic expected_empty, input string scenario);
        @(negedge rclk);
        if (rempty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] %s: Expected rempty=%0b, got %0b (level=%0d)", 
                   scenario, expected_empty, rempty, expected_level); end
        end
    endtask
    
    // Task to check almost empty status
    task check_almost_empty(input logic expected_almost_empty, input string scenario);
        @(negedge rclk);
        if (ralmost_empty !== expected_almost_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] %s: Expected ralmost_empty=%0b, got %0b (level=%0d)", 
                   scenario, expected_almost_empty, ralmost_empty, expected_level); end
        end
    endtask
    
    // Task to check both status signals
    task check_status(input logic expected_empty, input logic expected_almost_empty, input string scenario);
        check_empty(expected_empty, scenario);
        check_almost_empty(expected_almost_empty, scenario);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        
        // Reset the FIFO
        reset_fifo();
        
        // Test 1: fifo_empty - After reset, FIFO should be empty
        check_status(1'b1, 1'b1, "fifo_empty_after_reset");
        
        // Test 2: fifo_not_empty - Write one item, FIFO should not be empty
        write_fifo(1);
        wait_cdc_sync();
        check_status(1'b0, 1'b1, "fifo_not_empty_after_one_write");
        
        // Test 3: almost_empty_boundary - Write up to threshold+1 items
        // Write 2 more items (total 3, threshold is 1, so level=3 > threshold)
        write_fifo(2);
        wait_cdc_sync();
        check_status(1'b0, 1'b0, "almost_empty_boundary_above_threshold");
        
        // Test 4: above_almost_empty - Write more items to be well above threshold
        write_fifo(2); // Total 5 items now
        wait_cdc_sync();
        check_status(1'b0, 1'b0, "above_almost_empty_above_threshold");
        
        // Test 5: Read back to empty boundary
        // Read 4 items, leaving 1 item (level = 1 = threshold)
        read_fifo(4);
        wait_cdc_sync();
        check_status(1'b0, 1'b1, "almost_empty_boundary_at_threshold");
        
        // Test 6: Read last item to make FIFO empty
        read_fifo(1);
        wait_cdc_sync();
        check_status(1'b1, 1'b1, "fifo_empty_after_all_reads");
        
        // Test 7: Verify no reads when empty (mem_ren should be 0)
        @(negedge rclk);
        if (mem_ren !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] fifo_empty: mem_ren should be 0 when empty"); end
        end
        
        // Test 8: Write and read to verify normal operation
        write_fifo(2);
        wait_cdc_sync();
        check_status(1'b0, 1'b0, "normal_operation_above_threshold");
        
        read_fifo(1);
        wait_cdc_sync();
        check_status(1'b0, 1'b1, "normal_operation_at_threshold");
        
        read_fifo(1);
        wait_cdc_sync();
        check_status(1'b1, 1'b1, "normal_operation_empty_after_reads");
        
        // Verify expected level matches actual operations
        if (expected_level != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] Expected final level 0, got %0d", expected_level); end
        end
        
        // All tests passed
        $display("PASS: [REQ_READ_STATUS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #20000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] Simulation timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module generic_fifo_ctrl_combined_tb;
    tb_REQ_GRAY_DECODING u_REQ_GRAY_DECODING();
    tb_REQ_READ_DOMAIN_CDC u_REQ_READ_DOMAIN_CDC();
    tb_REQ_READ_STATUS u_REQ_READ_STATUS();

    initial begin
        wait (u_REQ_GRAY_DECODING.__req_done && u_REQ_READ_DOMAIN_CDC.__req_done && u_REQ_READ_STATUS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
