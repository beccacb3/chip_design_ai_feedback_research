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
    // Drives stimulus on negedge to avoid races with DUT's posedge sampling
    task automatic init_memory();
        // Initialize expected memory to known values via writes
        we = 1'b1;
        for (int i = 0; i < DEPTH; i++) begin
            @(negedge clk);
            a  = i[ADDR_WIDTH-1:0];
            di = 8'hA0 + i[7:0];
            expected_mem[i] = di;
        end
        // Deassert we after last write
        @(negedge clk);
        we = 1'b0;
        a  = '0;
        di = '0;
        // Wait one full cycle for stability
        @(posedge clk);
    endtask

    // Task to check read data against expected memory
    task automatic check_read(input logic [ADDR_WIDTH-1:0] addr);
        logic [DATA_WIDTH-1:0] expected_val;
        expected_val = expected_mem[addr];
        dpra = addr;
        // Allow time for combinational read to settle
        #2;
        if (dpo !== expected_val) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Read mismatch at address %0d. Expected %h, got %h",
                   addr, expected_val, dpo);
        end
    endtask

    // Task to perform a write attempt with we=0 and verify no change
    task automatic test_write_disabled(
        input logic [ADDR_WIDTH-1:0] write_addr,
        input logic [DATA_WIDTH-1:0] write_data
    );
        logic [DATA_WIDTH-1:0] old_val;
        old_val = expected_mem[write_addr];

        // Setup write attempt with we=0 on negedge to avoid races
        @(negedge clk);
        we = 1'b0;
        a  = write_addr;
        di = write_data;
        @(posedge clk);

        // Check that the value at write_addr is still old_val
        dpra = write_addr;
        #2;
        if (dpo !== old_val) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed when we=0 at address %0d. Expected %h, got %h",
                   write_addr, old_val, dpo);
        end

        // Also verify all other addresses are unchanged
        for (int i = 0; i < DEPTH; i++) begin
            if (i != write_addr) begin
                dpra = i[ADDR_WIDTH-1:0];
                #2;
                if (dpo !== expected_mem[i]) begin
                    $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory corrupted at address %0d during we=0 test. Expected %h, got %h",
                           i, expected_mem[i], dpo);
                end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk  = 1'b0;
        we   = 1'b0;
        a    = '0;
        dpra = '0;
        di   = '0;

        // Wait a few cycles for stabilization
        repeat(3) @(posedge clk);

        // Initialize memory with known pattern
        init_memory();

        // Verify initial reads after initialization
        $display("Verifying initial memory contents...");
        for (int i = 0; i < DEPTH; i++) begin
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

        // Additional corner: boundary addresses
        test_write_disabled(4'h0, 8'h11);
        test_write_disabled(4'hF, 8'hEE);

        // Final full memory integrity check
        $display("Performing final full memory integrity check...");
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i[ADDR_WIDTH-1:0]);
        end

        $display("PASS: [REQ_WRITE_DISABLED]");
        $finish;
    end

endmodule
