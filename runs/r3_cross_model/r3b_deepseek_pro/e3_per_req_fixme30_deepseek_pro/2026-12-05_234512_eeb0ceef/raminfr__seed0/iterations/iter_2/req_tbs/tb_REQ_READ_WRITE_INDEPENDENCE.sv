module tb_REQ_READ_WRITE_INDEPENDENCE;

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

    // Track which addresses have been written
    bit addr_written [0:DEPTH-1];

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

    // Task to initialize tracking arrays
    task automatic init_tracking();
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = 'x;
            addr_written[i] = 1'b0;
        end
    endtask

    // Task to perform a write operation
    // Drives signals at negedge, so posedge samples stable values
    task automatic do_write(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        @(negedge clk);
        we = 1'b1;
        a = addr;
        di = data;
        @(negedge clk);
        we = 1'b0;
        expected_mem[addr] = data;
        addr_written[addr] = 1'b1;
    endtask

    // Task to check read operation (after write has settled)
    task automatic check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected_data);
        dpra = addr;
        #1; // Allow combinational read to settle
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address %0d. Expected: %h, Got: %h",
                   addr, expected_data, dpo);
        end
    endtask

    // Task to check read operation without clock edge (asynchronous read)
    task automatic check_read_async(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected_data);
        dpra = addr;
        #1; // Allow combinational read to settle
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Async read mismatch at address %0d. Expected: %h, Got: %h",
                   addr, expected_data, dpo);
        end
    endtask

    // Task to initialize all memory locations with known values via writes
    task automatic init_all_memory();
        for (int i = 0; i < DEPTH; i++) begin
            do_write(i[ADDR_WIDTH-1:0], 8'h00);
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
        init_tracking();

        // Wait for initial settling
        repeat(2) @(posedge clk);

        // Initialize all memory to known values so reads return defined data
        init_all_memory();

        $display("Starting REQ_READ_WRITE_INDEPENDENCE tests...");

        // Test scenario: write_first_read_last
        // Write to address 0, then read from address 1 (different address)
        // This demonstrates simultaneous read/write independence
        begin
            $display("Test: write_first_read_last");
            // Write to address 0
            do_write(4'd0, 8'hAA);
            // Read from address 1 (should be 00 since initialized to 00)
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
            addr_written[4'd3] = 1'b1;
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
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Simultaneous read/write: read mismatch at address 5. Expected: 00, Got: %h", dpo);
            end
            // Complete write
            @(negedge clk);
            we = 1'b0;
            expected_mem[4'd4] = 8'hDD;
            addr_written[4'd4] = 1'b1;
            // Verify write
            check_read(4'd4, 8'hDD);
        end

        // Test read independence from we signal
        // we toggling without a posedge should not cause a write
        begin
            $display("Test: read independence from we");
            // Set we high but clear it before the next posedge
            @(negedge clk);
            we = 1'b1;
            a = 4'd6;
            di = 8'hEE;
            // Read from address 0 should still be AA regardless of we
            check_read_async(4'd0, 8'hAA);
            // Read from address 6 should still be 00 (not written yet)
            check_read_async(4'd6, 8'h00);
            // Clear we BEFORE the next posedge to prevent unintended write
            we = 1'b0;
            // Now advance to next negedge (posedge already passed with we=0)
            @(negedge clk);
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
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Multiple reads: address 0 mismatch. Expected: AA, Got: %h", dpo);
            end
            dpra = 4'd2;
            #1;
            if (dpo !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Multiple reads: address 2 mismatch. Expected: 55, Got: %h", dpo);
            end
            dpra = 4'd7;
            #1;
            if (dpo !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Multiple reads: address 7 mismatch. Expected: FF, Got: %h", dpo);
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
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read during write to same address: Expected old value 11, Got: %h", dpo);
            end
            // Complete write
            @(negedge clk);
            we = 1'b0;
            expected_mem[4'd8] = 8'h22;
            addr_written[4'd8] = 1'b1;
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
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read address change: address 10 mismatch. Expected: AB, Got: %h", dpo);
            end
            dpra = 4'd11;
            #1;
            if (dpo !== 8'hCD) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read address change: address 11 mismatch. Expected: CD, Got: %h", dpo);
            end
            @(posedge clk);
        end

        // Test write enable toggling without clock
        begin
            $display("Test: write enable toggling without clock");
            // Write initial value
            do_write(4'd12, 8'hEF);
            // Toggle we without allowing a posedge to sample we=1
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
            // Clear we before posedge to prevent write
            we = 1'b0;
            // Advance clock
            @(negedge clk);
            // Verify no write occurred (value still EF)
            check_read(4'd12, 8'hEF);
            // Now perform an actual write to address 12
            do_write(4'd12, 8'hFE);
            // Verify write occurred
            check_read(4'd12, 8'hFE);
        end

        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        $finish;
    end

endmodule
