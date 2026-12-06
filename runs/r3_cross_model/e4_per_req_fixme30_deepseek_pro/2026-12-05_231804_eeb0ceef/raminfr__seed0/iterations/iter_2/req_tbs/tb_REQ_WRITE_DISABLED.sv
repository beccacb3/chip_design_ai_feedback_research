module tb_REQ_WRITE_DISABLED;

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

    // Clock generation
    always #5 clk = ~clk;

    // Task to initialize memory to a known pattern
    task automatic init_memory();
        integer i;
        logic [7:0] init_val;
        // Write known values to all addresses
        we = 1'b1;
        for (i = 0; i < DEPTH; i++) begin
            @(negedge clk);  // Drive on negedge to avoid races with posedge sampling
            a = i[ADDR_WIDTH-1:0];
            init_val = 8'hA0 + i[7:0];
            di = init_val;
            expected_mem[i] = init_val;
        end
        @(negedge clk);
        we = 1'b0;
        @(posedge clk);
    endtask

    // Task to check read data against expected memory
    task automatic check_read(input logic [ADDR_WIDTH-1:0] addr);
        logic [DATA_WIDTH-1:0] expected_data;
        dpra = addr;
        #1; // Allow combinational read to settle
        expected_data = expected_mem[addr];
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Read mismatch at address %0d. Expected: %h, Got: %h",
                   addr, expected_data, dpo);
        end
    endtask

    // Task to perform a write attempt with we=0 and verify no change
    task automatic test_write_disabled(input logic [ADDR_WIDTH-1:0] addr,
                                       input logic [DATA_WIDTH-1:0] data);
        logic [DATA_WIDTH-1:0] pre_write_data;
        // Read current value before attempted write
        dpra = addr;
        #1;
        pre_write_data = dpo;

        // Verify pre-write value matches expected model
        if (pre_write_data !== expected_mem[addr]) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Pre-write mismatch at address %0d. Expected: %h, Got: %h",
                   addr, expected_mem[addr], pre_write_data);
        end

        // Attempt write with we=0
        @(negedge clk);  // Drive on negedge
        we = 1'b0;
        a = addr;
        di = data;
        @(posedge clk);
        #1;

        // Verify memory content unchanged via readback
        dpra = addr;
        #1;
        if (dpo !== pre_write_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory at address %0d changed when we=0. Before: %h, After: %h",
                   addr, pre_write_data, dpo);
        end

        // Verify expected memory model unchanged
        if (expected_mem[addr] !== pre_write_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Expected memory model inconsistency at address %0d", addr);
        end
    endtask

    // Main test sequence
    initial begin
        integer i;
        integer j;

        // Initialize
        clk = 1'b0;
        we = 1'b0;
        a = '0;
        dpra = '0;
        di = '0;

        // Wait for initial clock edges
        repeat(2) @(posedge clk);

        // Initialize memory with known pattern
        init_memory();

        // Verify initial reads across all addresses
        for (i = 0; i < DEPTH; i++) begin
            check_read(i[ADDR_WIDTH-1:0]);
        end

        // Scenario: disabled_zero_data
        // Attempt to write zero data with we=0 to various addresses
        $display("Testing disabled_zero_data scenario...");
        for (i = 0; i < DEPTH; i++) begin
            test_write_disabled(i[ADDR_WIDTH-1:0], 8'h00);
        end

        // Scenario: disabled_nonzero_data
        // Attempt to write non-zero data with we=0 to various addresses
        $display("Testing disabled_nonzero_data scenario...");
        for (i = 0; i < DEPTH; i++) begin
            test_write_disabled(i[ADDR_WIDTH-1:0], 8'hFF - i[7:0]);
        end

        // Additional corner case: write disabled to same address repeatedly
        $display("Testing repeated disabled writes to same address...");
        for (j = 0; j < 5; j++) begin
            test_write_disabled(4'h5, 8'hAA + j[7:0]);
        end

        // Additional corner case: write disabled while reading different address
        $display("Testing disabled write with simultaneous read from different address...");
        @(negedge clk);
        we = 1'b0;
        a = 4'h3;
        di = 8'hFF;
        dpra = 4'h7;
        @(posedge clk);
        #1;
        check_read(4'h7);
        // Verify address 3 unchanged
        check_read(4'h3);

        // Additional corner case: write disabled with address boundary values
        $display("Testing disabled write at address boundaries...");
        test_write_disabled(4'h0, 8'h00);
        test_write_disabled(4'hF, 8'hFF);

        // Final full memory verification
        $display("Performing final full memory verification...");
        for (i = 0; i < DEPTH; i++) begin
            check_read(i[ADDR_WIDTH-1:0]);
        end

        $display("PASS: [REQ_WRITE_DISABLED]");
        $finish;
    end

endmodule
