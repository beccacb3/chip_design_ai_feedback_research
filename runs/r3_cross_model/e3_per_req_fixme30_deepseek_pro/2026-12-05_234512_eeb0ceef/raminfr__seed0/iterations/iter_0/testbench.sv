`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters (matching the actual DUT interface)
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH = 16;

    // Testbench signals
    logic clk;
    logic we;
    logic [ADDR_WIDTH-1:0] a;
    logic [ADDR_WIDTH-1:0] dpra;
    logic [DATA_WIDTH-1:0] di;
    wire  [DATA_WIDTH-1:0] dpo;

    // Expected memory model
    logic [DATA_WIDTH-1:0] expected_mem [0:DEPTH-1];

    // Clock generation
    always #5 clk = ~clk;

    // DUT instantiation
    raminfr #(
        .addr_width(ADDR_WIDTH),
        .data_width(DATA_WIDTH),
        .depth(DEPTH)
    ) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );

    // Task to initialize memory to a known state via writes
    task automatic init_memory();
        integer i;
        we = 1'b1;
        for (i = 0; i < DEPTH; i++) begin
            a = i[ADDR_WIDTH-1:0];
            di = i[DATA_WIDTH-1:0]; // Write address value as data
            expected_mem[i] = i[DATA_WIDTH-1:0];
            @(posedge clk);
        end
        we = 1'b0;
        // Wait a cycle for stability
        @(posedge clk);
    endtask

    // Task to write a single location and update expected memory
    task automatic write_location(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        we = 1'b1;
        a = addr;
        di = data;
        expected_mem[addr] = data;
        @(posedge clk);
        we = 1'b0;
    endtask

    // Task to check read output against expected memory
    task automatic check_read(input [ADDR_WIDTH-1:0] read_addr, input string scenario);
        logic [DATA_WIDTH-1:0] expected_val;
        dpra = read_addr;
        // Allow combinational read to settle
        #1;
        expected_val = expected_mem[read_addr];
        if (dpo !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: dpra=%0d, expected=%0d, got=%0d",
                   scenario, read_addr, expected_val, dpo); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        we = 1'b0;
        a = '0;
        dpra = '0;
        di = '0;

        // Initialize expected memory to unknown to catch uninitialized reads
        // (We will initialize via DUT writes before any read checks)
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = 'x;
        end

        // Wait a few cycles for reset-like stabilization
        repeat(3) @(posedge clk);

        // Initialize memory with known pattern
        init_memory();

        // --- Test Scenario: read_first_address ---
        $display("Testing read_first_address...");
        check_read(4'd0, "read_first_address");

        // --- Test Scenario: read_last_address ---
        $display("Testing read_last_address...");
        check_read(4'd15, "read_last_address");

        // --- Test Scenario: read_zero_data ---
        $display("Testing read_zero_data...");
        // Write zero to a specific location
        write_location(4'd5, 8'h00);
        // Read back and verify
        check_read(4'd5, "read_zero_data");

        // --- Test Scenario: read_nonzero_data ---
        $display("Testing read_nonzero_data...");
        // Write non-zero data to a location
        write_location(4'd10, 8'hA5);
        // Read back and verify
        check_read(4'd10, "read_nonzero_data");

        // Additional corner: read after multiple writes to same location
        $display("Testing read after multiple writes...");
        write_location(4'd3, 8'h12);
        check_read(4'd3, "read_after_first_write");
        write_location(4'd3, 8'h34);
        check_read(4'd3, "read_after_second_write");

        // Additional corner: read while write is happening (different addresses)
        $display("Testing simultaneous read/write different addresses...");
        // Setup: write to address 7, read from address 8
        we = 1'b1;
        a = 4'd7;
        di = 8'hFF;
        expected_mem[4'd7] = 8'hFF;
        dpra = 4'd8;
        @(posedge clk);
        we = 1'b0;
        #1;
        // Check that read from address 8 is unaffected
        if (dpo !== expected_mem[4'd8]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] simultaneous_rw_diff_addr: expected=%0d, got=%0d",
                   expected_mem[4'd8], dpo); end
        end
        // Also verify the write took effect
        check_read(4'd7, "verify_write_during_simul_rw");

        // Additional corner: read from all addresses to ensure continuous availability
        $display("Testing read from all addresses...");
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i[ADDR_WIDTH-1:0], $sformatf("read_all_addr_%0d", i));
        end

        // Additional corner: read after write to same address (read during write cycle)
        $display("Testing read during write to same address...");
        // Write to address 2
        we = 1'b1;
        a = 4'd2;
        di = 8'hAB;
        expected_mem[4'd2] = 8'hAB;
        dpra = 4'd2;
        @(posedge clk);
        we = 1'b0;
        #1;
        // After write, read should reflect new value
        if (dpo !== expected_mem[4'd2]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_after_write_same_addr: expected=%0d, got=%0d",
                   expected_mem[4'd2], dpo); end
        end

        // All checks passed
        $display("PASS: [REQ_READ_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_WRITE_INDEPENDENCE =====
module tb_REQ_READ_WRITE_INDEPENDENCE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH = 16;

    // Testbench signals
    logic clk;
    logic we;
    logic [ADDR_WIDTH-1:0] a;
    logic [ADDR_WIDTH-1:0] dpra;
    logic [DATA_WIDTH-1:0] di;
    wire  [DATA_WIDTH-1:0] dpo;

    // Expected memory model
    logic [DATA_WIDTH-1:0] expected_mem [0:DEPTH-1];

    // Clock generation
    always #5 clk = ~clk;

    // DUT instantiation
    raminfr #(
        .addr_width(ADDR_WIDTH),
        .data_width(DATA_WIDTH),
        .depth(DEPTH)
    ) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );

    // Task to initialize memory
    task automatic init_memory();
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = 8'h00;
        end
    endtask

    // Task to perform a write operation
    task automatic do_write(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        @(negedge clk);
        we = 1'b1;
        a = addr;
        di = data;
        @(negedge clk);
        we = 1'b0;
        expected_mem[addr] = data;
    endtask

    // Task to check read operation
    task automatic check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected_data);
        dpra = addr;
        #1; // Allow combinational read to settle
        if (dpo !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address %0d. Expected: %h, Got: %h",
                   addr, expected_data, dpo); end
        end
    endtask

    // Task to check read operation without clock edge (asynchronous read)
    task automatic check_read_async(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected_data);
        dpra = addr;
        #1; // Allow combinational read to settle
        if (dpo !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Async read mismatch at address %0d. Expected: %h, Got: %h",
                   addr, expected_data, dpo); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        we = 1'b0;
        a = '0;
        dpra = '0;
        di = '0;
        init_memory();

        // Wait for initial reset-like state
        repeat(2) @(posedge clk);

        $display("Starting REQ_READ_WRITE_INDEPENDENCE tests...");

        // Test scenario: write_first_read_last
        // Write to address 0, then read from address 1 (different address)
        // This demonstrates simultaneous read/write independence
        begin
            $display("Test: write_first_read_last");
            // Write to address 0
            do_write(4'd0, 8'hAA);
            // Read from address 1 (should be 0 since not written)
            check_read(4'd1, 8'h00);
            // Read from address 0 (should be AA)
            check_read(4'd0, 8'hAA);
        end

        // Test scenario: write_last_read_first
        // Write to address 2, then read from address 0 (previously written)
        begin
            $display("Test: write_last_read_first");
            // Write to address 2
            do_write(4'd2, 8'h55);
            // Read from address 0 (should still be AA)
            check_read(4'd0, 8'hAA);
            // Read from address 2 (should be 55)
            check_read(4'd2, 8'h55);
        end

        // Test asynchronous read during write operation
        // Read should be independent of we and clock
        begin
            $display("Test: asynchronous read during write");
            // Setup write to address 3
            @(negedge clk);
            we = 1'b1;
            a = 4'd3;
            di = 8'hCC;
            // Before clock edge, read from address 3 should still be old value (00)
            check_read_async(4'd3, 8'h00);
            // Read from address 0 should still be AA
            check_read_async(4'd0, 8'hAA);
            // Apply clock edge to complete write
            @(negedge clk);
            we = 1'b0;
            expected_mem[4'd3] = 8'hCC;
            // After write, read from address 3 should be CC
            check_read(4'd3, 8'hCC);
        end

        // Test simultaneous read and write at different addresses
        begin
            $display("Test: simultaneous read/write at different addresses");
            // Write to address 4 while reading from address 5
            @(negedge clk);
            we = 1'b1;
            a = 4'd4;
            di = 8'hDD;
            dpra = 4'd5;
            #1;
            // Read should show old value at address 5 (00)
            if (dpo !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Simultaneous read/write: read mismatch at address 5. Expected: 00, Got: %h", dpo); end
            end
            // Complete write
            @(negedge clk);
            we = 1'b0;
            expected_mem[4'd4] = 8'hDD;
            // Verify write
            check_read(4'd4, 8'hDD);
        end

        // Test read independence from we signal
        begin
            $display("Test: read independence from we");
            // Set we high but don't clock
            @(negedge clk);
            we = 1'b1;
            a = 4'd6;
            di = 8'hEE;
            // Read from address 0 should still be AA regardless of we
            check_read_async(4'd0, 8'hAA);
            // Read from address 6 should still be 00 (not written yet)
            check_read_async(4'd6, 8'h00);
            // Clear we without writing
            @(negedge clk);
            we = 1'b0;
            // Address 6 should still be 00
            check_read(4'd6, 8'h00);
        end

        // Test multiple reads during same cycle
        begin
            $display("Test: multiple reads during same cycle");
            // Write to address 7
            do_write(4'd7, 8'hFF);
            // Read multiple addresses in same cycle
            @(negedge clk);
            dpra = 4'd0;
            #1;
            if (dpo !== 8'hAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Multiple reads: address 0 mismatch. Expected: AA, Got: %h", dpo); end
            end
            dpra = 4'd2;
            #1;
            if (dpo !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Multiple reads: address 2 mismatch. Expected: 55, Got: %h", dpo); end
            end
            dpra = 4'd7;
            #1;
            if (dpo !== 8'hFF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Multiple reads: address 7 mismatch. Expected: FF, Got: %h", dpo); end
            end
            @(posedge clk);
        end

        // Test read during write to same address (read should show old value)
        begin
            $display("Test: read during write to same address");
            // Write initial value to address 8
            do_write(4'd8, 8'h11);
            // Now write new value but read before clock edge
            @(negedge clk);
            we = 1'b1;
            a = 4'd8;
            di = 8'h22;
            dpra = 4'd8;
            #1;
            // Read should show old value (11) because write hasn't occurred yet
            if (dpo !== 8'h11) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read during write to same address: Expected old value 11, Got: %h", dpo); end
            end
            // Complete write
            @(negedge clk);
            we = 1'b0;
            expected_mem[4'd8] = 8'h22;
            // Now read should show new value
            check_read(4'd8, 8'h22);
        end

        // Test all addresses with pattern
        begin
            $display("Test: all addresses pattern");
            // Write unique pattern to each address
            for (int i = 0; i < DEPTH; i++) begin
                do_write(i[ADDR_WIDTH-1:0], i[DATA_WIDTH-1:0] ^ 8'hAA);
            end
            // Read all addresses and verify
            for (int i = 0; i < DEPTH; i++) begin
                check_read(i[ADDR_WIDTH-1:0], i[DATA_WIDTH-1:0] ^ 8'hAA);
            end
        end

        // Test read address changes without clock
        begin
            $display("Test: read address changes without clock");
            // Write known values
            do_write(4'd10, 8'hAB);
            do_write(4'd11, 8'hCD);
            // Change read address multiple times without clock edge
            @(negedge clk);
            dpra = 4'd10;
            #1;
            if (dpo !== 8'hAB) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read address change: address 10 mismatch. Expected: AB, Got: %h", dpo); end
            end
            dpra = 4'd11;
            #1;
            if (dpo !== 8'hCD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read address change: address 11 mismatch. Expected: CD, Got: %h", dpo); end
            end
            @(posedge clk);
        end

        // Test write enable toggling without clock
        begin
            $display("Test: write enable toggling without clock");
            // Write initial value
            do_write(4'd12, 8'hEF);
            // Toggle we without clock edge
            @(negedge clk);
            we = 1'b1;
            a = 4'd12;
            di = 8'hFE;
            // Read should still show old value
            check_read_async(4'd12, 8'hEF);
            // Toggle we off
            we = 1'b0;
            // Read should still show old value
            check_read_async(4'd12, 8'hEF);
            // Toggle we on again
            we = 1'b1;
            // Read should still show old value
            check_read_async(4'd12, 8'hEF);
            // Complete write
            @(negedge clk);
            we = 1'b0;
            expected_mem[4'd12] = 8'hFE;
            // Verify write occurred
            check_read(4'd12, 8'hFE);
        end

        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_DISABLED =====
module tb_REQ_WRITE_DISABLED;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH = 16;

    // Testbench signals
    logic clk;
    logic we;
    logic [ADDR_WIDTH-1:0] a;
    logic [ADDR_WIDTH-1:0] dpra;
    logic [DATA_WIDTH-1:0] di;
    wire  [DATA_WIDTH-1:0] dpo;

    // Expected memory model
    logic [DATA_WIDTH-1:0] expected_mem [0:DEPTH-1];

    // Clock generation
    always #5 clk = ~clk;

    // DUT instantiation
    raminfr #(
        .addr_width(ADDR_WIDTH),
        .data_width(DATA_WIDTH),
        .depth(DEPTH)
    ) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );

    // Task to initialize memory to a known pattern
    task automatic init_memory();
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = 8'h00;
        end
        // Write known values to all addresses
        we = 1'b1;
        for (int i = 0; i < DEPTH; i++) begin
            a   = i[ADDR_WIDTH-1:0];
            di  = 8'hA0 + i[7:0];
            @(posedge clk);
            expected_mem[i] = di;
        end
        we = 1'b0;
        @(posedge clk);
    endtask

    // Task to check read data against expected memory
    task automatic check_read(input logic [ADDR_WIDTH-1:0] addr);
        logic [DATA_WIDTH-1:0] expected_val;
        expected_val = expected_mem[addr];
        // Allow time for combinational read to settle
        #1;
        if (dpo !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Read mismatch at address %0d. Expected %h, got %h",
                   addr, expected_val, dpo); end
        end
    endtask

    // Task to perform a write attempt with we=0 and verify no change
    task automatic test_write_disabled(
        input logic [ADDR_WIDTH-1:0] write_addr,
        input logic [DATA_WIDTH-1:0] write_data
    );
        logic [DATA_WIDTH-1:0] old_val;
        old_val = expected_mem[write_addr];

        // Setup write attempt with we=0
        we = 1'b0;
        a  = write_addr;
        di = write_data;
        @(posedge clk);

        // Expected memory should remain unchanged
        // Check that the value at write_addr is still old_val
        dpra = write_addr;
        #1;
        if (dpo !== old_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed when we=0 at address %0d. Expected %h, got %h",
                   write_addr, old_val, dpo); end
        end

        // Also verify all other addresses are unchanged
        for (int i = 0; i < DEPTH; i++) begin
            if (i != write_addr) begin
                dpra = i[ADDR_WIDTH-1:0];
                #1;
                if (dpo !== expected_mem[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory corrupted at address %0d during we=0 test. Expected %h, got %h",
                           i, expected_mem[i], dpo); end
                end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        we  = 1'b0;
        a   = '0;
        dpra = '0;
        di  = '0;

        // Wait a few cycles for reset-like stabilization
        repeat(3) @(posedge clk);

        // Initialize memory with known pattern
        init_memory();

        // Verify initial reads
        for (int i = 0; i < DEPTH; i++) begin
            dpra = i[ADDR_WIDTH-1:0];
            check_read(i[ADDR_WIDTH-1:0]);
        end

        // --- Scenario: disabled_zero_data ---
        // Attempt to write zero data with we=0 to various addresses
        $display("Testing disabled_zero_data...");
        for (int i = 0; i < DEPTH; i++) begin
            test_write_disabled(i[ADDR_WIDTH-1:0], 8'h00);
        end

        // --- Scenario: disabled_nonzero_data ---
        // Attempt to write non-zero data with we=0 to various addresses
        $display("Testing disabled_nonzero_data...");
        for (int i = 0; i < DEPTH; i++) begin
            test_write_disabled(i[ADDR_WIDTH-1:0], 8'hFF - i[7:0]);
        end

        // Additional corner: write to same address multiple times with we=0
        $display("Testing repeated disabled writes to same address...");
        test_write_disabled(4'h5, 8'hAA);
        test_write_disabled(4'h5, 8'hBB);
        test_write_disabled(4'h5, 8'hCC);

        // Additional corner: we=0 with address out of normal range (if applicable)
        // All addresses within DEPTH are valid, so just test boundaries
        test_write_disabled(4'h0, 8'h11);
        test_write_disabled(4'hF, 8'hEE);

        // Final full memory integrity check
        $display("Performing final full memory integrity check...");
        for (int i = 0; i < DEPTH; i++) begin
            dpra = i[ADDR_WIDTH-1:0];
            check_read(i[ADDR_WIDTH-1:0]);
        end

        $display("PASS: [REQ_WRITE_DISABLED]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module raminfr_combined_tb;
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_READ_WRITE_INDEPENDENCE u_REQ_READ_WRITE_INDEPENDENCE();
    tb_REQ_WRITE_DISABLED u_REQ_WRITE_DISABLED();

    initial begin
        wait (u_REQ_READ_OPERATION.__req_done && u_REQ_READ_WRITE_INDEPENDENCE.__req_done && u_REQ_WRITE_DISABLED.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
