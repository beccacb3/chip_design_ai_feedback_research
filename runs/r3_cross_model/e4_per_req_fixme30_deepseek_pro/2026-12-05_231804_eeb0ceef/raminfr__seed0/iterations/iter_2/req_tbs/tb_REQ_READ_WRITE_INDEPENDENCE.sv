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

    // Task to initialize expected memory to unknown to match DUT
    task automatic init_expected_mem;
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = 'x;
        end
    endtask

    // Task to perform a write operation and update expected memory
    task automatic do_write(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] data);
        @(negedge clk);
        we = 1'b1;
        a = addr;
        di = data;
        @(negedge clk);
        we = 1'b0;
        expected_mem[addr] = data;
    endtask

    // Task to check read output against expected memory
    task automatic check_read(input logic [ADDR_WIDTH-1:0] read_addr);
        logic [DATA_WIDTH-1:0] expected_data;
        dpra = read_addr;
        #1; // Allow combinational read to settle
        expected_data = expected_mem[read_addr];
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address %0d. Expected: %0h, Got: %0h",
                   read_addr, expected_data, dpo);
        end
    endtask

    // Task to perform simultaneous write and read at different addresses
    task automatic simultaneous_write_read(
        input logic [ADDR_WIDTH-1:0] write_addr,
        input logic [DATA_WIDTH-1:0] write_data,
        input logic [ADDR_WIDTH-1:0] read_addr
    );
        @(negedge clk);
        we = 1'b1;
        a = write_addr;
        di = write_data;
        dpra = read_addr;
        @(negedge clk);
        we = 1'b0;
        expected_mem[write_addr] = write_data;
        // Check read output after write completes
        #1;
        if (dpo !== expected_mem[read_addr]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Simultaneous read mismatch. Write addr: %0d, Read addr: %0d. Expected: %0h, Got: %0h",
                   write_addr, read_addr, expected_mem[read_addr], dpo);
        end
    endtask

    // Main test sequence
    initial begin
        // Declare all local variables at the beginning
        logic [ADDR_WIDTH-1:0] loop_addr;
        logic [DATA_WIDTH-1:0] loop_data;
        logic [DATA_WIDTH-1:0] read_val1;
        int i;

        // Initialize
        clk = 1'b0;
        we = 1'b0;
        a = '0;
        dpra = '0;
        di = '0;
        init_expected_mem;

        // Wait for initial reset-like state
        repeat(2) @(posedge clk);

        // ------------------------------------------------------------
        // Initialize all memory locations with known values via writes
        // so that subsequent reads return deterministic data.
        // ------------------------------------------------------------
        for (i = 0; i < DEPTH; i++) begin
            loop_addr = i[ADDR_WIDTH-1:0];
            do_write(loop_addr, 8'h00);
        end

        // ------------------------------------------------------------
        // Scenario: write_first_read_last
        // Description: Write to an address, then read from a different address.
        // Verify that the read operation is independent of the clock and we.
        // ------------------------------------------------------------
        $display("Starting scenario: write_first_read_last");

        // Write to address 0
        do_write(4'd0, 8'hA5);

        // Read from address 1 (should be 0x00 since initialized)
        check_read(4'd1);

        // Write to address 1
        do_write(4'd1, 8'h5A);

        // Read from address 0 (should still be 0xA5)
        check_read(4'd0);

        // Read from address 1 (should be 0x5A)
        check_read(4'd1);

        // Read from address 2 (should be 0x00)
        check_read(4'd2);

        $display("PASS: write_first_read_last scenario completed");

        // ------------------------------------------------------------
        // Scenario: write_last_read_first
        // Description: Read from an address, then write to a different address.
        // Verify that the read operation is independent of the clock and we.
        // ------------------------------------------------------------
        $display("Starting scenario: write_last_read_first");

        // Read from address 3 (should be 0x00)
        check_read(4'd3);

        // Write to address 4
        do_write(4'd4, 8'h3C);

        // Read from address 3 again (should still be 0x00)
        check_read(4'd3);

        // Read from address 4 (should be 0x3C)
        check_read(4'd4);

        // Write to address 3
        do_write(4'd3, 8'hC3);

        // Read from address 4 (should still be 0x3C)
        check_read(4'd4);

        // Read from address 3 (should be 0xC3)
        check_read(4'd3);

        $display("PASS: write_last_read_first scenario completed");

        // ------------------------------------------------------------
        // Additional corner cases for read/write independence
        // ------------------------------------------------------------

        // Test: Read during write (different addresses) - simultaneous access
        $display("Starting simultaneous read/write tests");

        // Write to address 5, read from address 6 simultaneously
        simultaneous_write_read(4'd5, 8'h11, 4'd6);

        // Verify both addresses after operation
        check_read(4'd5); // Should be 0x11
        check_read(4'd6); // Should be 0x00

        // Write to address 6, read from address 5 simultaneously
        simultaneous_write_read(4'd6, 8'h22, 4'd5);

        // Verify both addresses after operation
        check_read(4'd5); // Should be 0x11
        check_read(4'd6); // Should be 0x22

        // Test: Read from same address being written (write address != read address in this test)
        // Write to address 7, read from address 8
        simultaneous_write_read(4'd7, 8'h33, 4'd8);
        check_read(4'd7); // Should be 0x33
        check_read(4'd8); // Should be 0x00

        // Test: Multiple writes and reads interleaved
        do_write(4'd9, 8'h44);
        check_read(4'd10);
        do_write(4'd10, 8'h55);
        check_read(4'd9);
        check_read(4'd10);

        // Test: Read from all addresses to ensure no cross-contamination
        for (i = 0; i < DEPTH; i++) begin
            loop_addr = i[ADDR_WIDTH-1:0];
            check_read(loop_addr);
        end

        // Test: Write to all addresses and verify
        for (i = 0; i < DEPTH; i++) begin
            loop_addr = i[ADDR_WIDTH-1:0];
            loop_data = (i * 8'h10);
            do_write(loop_addr, loop_data[DATA_WIDTH-1:0]);
        end

        for (i = 0; i < DEPTH; i++) begin
            loop_addr = i[ADDR_WIDTH-1:0];
            check_read(loop_addr);
        end

        // Test: Read independence from we signal
        // Set we high but don't clock, verify read still works
        @(negedge clk);
        we = 1'b1;
        a = 4'd0;
        di = 8'hFF;
        dpra = 4'd1;
        #1;
        if (dpo !== expected_mem[4'd1]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read affected by we signal. Expected: %0h, Got: %0h",
                   expected_mem[4'd1], dpo);
        end
        @(negedge clk);
        we = 1'b0;

        // Test: Read independence from clock edges
        // Verify read output is stable between clock edges
        dpra = 4'd2;
        #1;
        read_val1 = dpo;
        #3; // Wait some time within same clock cycle
        if (dpo !== read_val1) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read output not stable between clock edges. Expected: %0h, Got: %0h",
                   read_val1, dpo);
        end

        // Test: Read from address being written to (same address) during write
        // Write to address 15, read from address 15 simultaneously
        simultaneous_write_read(4'd15, 8'hEE, 4'd15);
        // After write, read should reflect new value
        check_read(4'd15);

        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
