module tb_REQ_READ_OPERATION;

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
    // Drives inputs on negedge to avoid races with DUT sampling on posedge
    task automatic init_memory();
        integer i;
        logic [ADDR_WIDTH-1:0] addr_val;
        logic [DATA_WIDTH-1:0] data_val;
        for (i = 0; i < DEPTH; i++) begin
            addr_val = i[ADDR_WIDTH-1:0];
            data_val = i[DATA_WIDTH-1:0];
            @(negedge clk);
            we = 1'b1;
            a = addr_val;
            di = data_val;
            expected_mem[i] = data_val;
        end
        @(negedge clk);
        we = 1'b0;
        // Wait one full cycle for stability
        @(posedge clk);
    endtask

    // Task to write a single location and update expected memory
    // Drives inputs on negedge to avoid races
    task automatic write_location(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        @(negedge clk);
        we = 1'b1;
        a = addr;
        di = data;
        expected_mem[addr] = data;
        @(negedge clk);
        we = 1'b0;
        @(posedge clk);
    endtask

    // Task to check read output against expected memory
    task automatic check_read(input [ADDR_WIDTH-1:0] read_addr, input string scenario);
        logic [DATA_WIDTH-1:0] expected_val;
        dpra = read_addr;
        // Allow combinational read to settle (delta cycles)
        #1;
        expected_val = expected_mem[read_addr];
        if (dpo !== expected_val) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: dpra=%0d, expected=%0d, got=%0d",
                   scenario, read_addr, expected_val, dpo);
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
        @(negedge clk);
        we = 1'b1;
        a = 4'd7;
        di = 8'hFF;
        expected_mem[4'd7] = 8'hFF;
        dpra = 4'd8;
        @(posedge clk);
        @(negedge clk);
        we = 1'b0;
        #1;
        // Check that read from address 8 is unaffected
        if (dpo !== expected_mem[4'd8]) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] simultaneous_rw_diff_addr: expected=%0d, got=%0d",
                   expected_mem[4'd8], dpo);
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
        @(negedge clk);
        we = 1'b1;
        a = 4'd2;
        di = 8'hAB;
        expected_mem[4'd2] = 8'hAB;
        dpra = 4'd2;
        @(posedge clk);
        @(negedge clk);
        we = 1'b0;
        #1;
        // After write, read should reflect new value
        if (dpo !== expected_mem[4'd2]) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_after_write_same_addr: expected=%0d, got=%0d",
                   expected_mem[4'd2], dpo);
        end

        // All checks passed
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
