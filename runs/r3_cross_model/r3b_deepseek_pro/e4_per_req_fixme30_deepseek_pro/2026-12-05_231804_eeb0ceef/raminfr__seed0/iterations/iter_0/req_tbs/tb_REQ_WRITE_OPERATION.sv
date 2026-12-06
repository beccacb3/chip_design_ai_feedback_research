module tb_REQ_WRITE_OPERATION;

    // DUT parameters (matching the default DUT parameters)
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

    // Reference model (expected memory contents)
    logic [DATA_WIDTH-1:0] expected_ram [0:DEPTH-1];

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

    // Task to initialize the testbench state
    task automatic init_test();
        integer i;
        clk = 0;
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        // Initialize expected memory to unknown to catch uninitialized reads
        for (i = 0; i < DEPTH; i++) begin
            expected_ram[i] = 'x;
        end
        // Apply reset-like state: perform a few cycles with we=0
        repeat(2) @(posedge clk);
    endtask

    // Task to perform a write operation and update the reference model
    task automatic do_write(
        input [ADDR_WIDTH-1:0] addr,
        input [DATA_WIDTH-1:0] data
    );
        // Drive write signals before the clock edge
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        // Wait for the rising edge where the write takes effect
        @(posedge clk);
        // Update expected memory
        expected_ram[addr] = data;
        // Deassert write enable after the edge
        @(negedge clk);
        we = 0;
    endtask

    // Task to check that reading from a specific address matches the expected value
    task automatic check_read(
        input [ADDR_WIDTH-1:0] addr,
        input string context
    );
        logic [DATA_WIDTH-1:0] actual;
        logic [DATA_WIDTH-1:0] expected_val;
        // Drive the read address
        dpra = addr;
        // Allow combinational read to settle
        #1;
        actual = dpo;
        expected_val = expected_ram[addr];
        if (actual !== expected_val) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - Read mismatch at address %0d. Expected: %h, Actual: %h",
                   context, addr, expected_val, actual);
        end
    endtask

    // Task to write and immediately verify via read
    task automatic write_and_verify(
        input [ADDR_WIDTH-1:0] addr,
        input [DATA_WIDTH-1:0] data,
        input string context
    );
        do_write(addr, data);
        check_read(addr, context);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        init_test();

        // ------------------------------------------------------------
        // Test 1: write_first_address
        // ------------------------------------------------------------
        $display("Running: write_first_address");
        write_and_verify(4'd0, 8'hA5, "write_first_address");

        // ------------------------------------------------------------
        // Test 2: write_last_address
        // ------------------------------------------------------------
        $display("Running: write_last_address");
        write_and_verify(4'd15, 8'h5A, "write_last_address");

        // ------------------------------------------------------------
        // Test 3: write_zero_data
        // ------------------------------------------------------------
        $display("Running: write_zero_data");
        write_and_verify(4'd7, 8'h00, "write_zero_data");

        // ------------------------------------------------------------
        // Test 4: write_nonzero_data
        // ------------------------------------------------------------
        $display("Running: write_nonzero_data");
        write_and_verify(4'd3, 8'hFF, "write_nonzero_data");

        // ------------------------------------------------------------
        // Additional corner case: Overwrite a location and verify
        // ------------------------------------------------------------
        $display("Running: overwrite_location");
        // Write initial value
        do_write(4'd5, 8'h11);
        check_read(4'd5, "overwrite_location_initial");
        // Overwrite with new value
        write_and_verify(4'd5, 8'h22, "overwrite_location_updated");

        // ------------------------------------------------------------
        // Additional corner case: Write to all addresses with pattern
        // ------------------------------------------------------------
        $display("Running: write_all_addresses");
        for (int i = 0; i < DEPTH; i++) begin
            do_write(i[ADDR_WIDTH-1:0], i[DATA_WIDTH-1:0] + 8'h10);
        end
        // Verify all addresses
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i[ADDR_WIDTH-1:0], $sformatf("write_all_addresses[%0d]", i));
        end

        // ------------------------------------------------------------
        // Additional corner case: Write with we=0 should not change memory
        // ------------------------------------------------------------
        $display("Running: write_disabled");
        // Write a known value to an address
        do_write(4'd10, 8'hAB);
        check_read(4'd10, "write_disabled_before");
        // Attempt to write with we=0
        @(negedge clk);
        we = 0;
        a = 4'd10;
        di = 8'hCD;
        @(posedge clk);
        // Memory should remain unchanged
        check_read(4'd10, "write_disabled_after");

        // ------------------------------------------------------------
        // Additional corner case: Read from an address that was never written
        // (should be 'x in expected model, DUT may have unknown)
        // We only check that writes do not corrupt other addresses
        // ------------------------------------------------------------
        $display("Running: no_cross_address_corruption");
        // Write to address 2
        do_write(4'd2, 8'h3C);
        // Check that address 3 (never written) is not affected
        // Note: expected_ram[3] is 'x, so we skip strict check for unwritten locations
        // Instead, verify that address 2 still holds its value
        check_read(4'd2, "no_cross_address_corruption_addr2");
        // Write to address 3
        do_write(4'd3, 8'h4D);
        // Verify address 2 is still intact
        check_read(4'd2, "no_cross_address_corruption_addr2_after_write_addr3");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
