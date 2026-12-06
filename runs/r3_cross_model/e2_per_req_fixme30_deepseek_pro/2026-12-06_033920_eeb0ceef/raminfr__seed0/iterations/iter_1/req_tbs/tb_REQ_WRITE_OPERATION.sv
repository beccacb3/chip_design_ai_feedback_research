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
    task automatic init;
        integer i;
        clk = 0;
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        // Initialize expected_ram to zeros
        for (i = 0; i < DEPTH; i++) begin
            expected_ram[i] = 8'h00;
        end
        // Initialize DUT memory by writing zeros to all addresses
        for (i = 0; i < DEPTH; i++) begin
            @(negedge clk);
            we = 1;
            a = i[ADDR_WIDTH-1:0];
            di = 8'h00;
            @(posedge clk);
        end
        @(negedge clk);
        we = 0;
        a = 0;
        di = 0;
        // Allow a couple of cycles for stabilization
        repeat(2) @(posedge clk);
    endtask

    // Task to perform a write operation and update the reference model
    task automatic do_write;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] data;
        // Drive write signals before the clock edge
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        // Wait for the rising edge to sample
        @(posedge clk);
        // Update expected memory
        expected_ram[addr] = data;
        // Deassert write enable after the edge
        @(negedge clk);
        we = 0;
    endtask

    // Task to check read data against the reference model
    task automatic check_read;
        input [ADDR_WIDTH-1:0] addr;
        input string context;
        logic [DATA_WIDTH-1:0] expected_data;
        // Drive read address
        dpra = addr;
        // Allow combinational read to settle
        #10;
        expected_data = expected_ram[addr];
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Read from address %0d mismatch. Expected %0h, got %0h",
                   context, addr, expected_data, dpo);
        end
    endtask

    // Main test sequence
    initial begin
        init();

        // ------------------------------------------------------------
        // Test 1: write_first_address
        // ------------------------------------------------------------
        $display("Running: write_first_address");
        do_write(4'd0, 8'hA5);
        check_read(4'd0, "write_first_address");

        // ------------------------------------------------------------
        // Test 2: write_last_address
        // ------------------------------------------------------------
        $display("Running: write_last_address");
        do_write(4'd15, 8'h5A);
        check_read(4'd15, "write_last_address");

        // ------------------------------------------------------------
        // Test 3: write_zero_data
        // ------------------------------------------------------------
        $display("Running: write_zero_data");
        // First write non-zero to a location, then overwrite with zero
        do_write(4'd7, 8'hFF);
        check_read(4'd7, "write_zero_data_precheck");
        do_write(4'd7, 8'h00);
        check_read(4'd7, "write_zero_data");

        // ------------------------------------------------------------
        // Test 4: write_nonzero_data
        // ------------------------------------------------------------
        $display("Running: write_nonzero_data");
        do_write(4'd3, 8'hC3);
        check_read(4'd3, "write_nonzero_data");

        // ------------------------------------------------------------
        // Additional corner cases to ensure write isolation
        // ------------------------------------------------------------
        $display("Running: write_isolation_check");
        // Write to address 5 and verify address 6 is unchanged
        do_write(4'd5, 8'hAB);
        check_read(4'd5, "write_isolation_check_addr5");
        check_read(4'd6, "write_isolation_check_addr6_unchanged");

        // Write to address 10 and verify address 0 still holds its value
        do_write(4'd10, 8'hCD);
        check_read(4'd10, "write_isolation_check_addr10");
        check_read(4'd0, "write_isolation_check_addr0_unchanged");

        // ------------------------------------------------------------
        // Verify that write does not occur when we=0
        // ------------------------------------------------------------
        $display("Running: we_deasserted_no_write");
        // Attempt to write with we=0
        @(negedge clk);
        we = 0;
        a = 4'd2;
        di = 8'hFF;
        @(posedge clk);
        @(negedge clk);
        // Address 2 should still be 0 (initialized value)
        check_read(4'd2, "we_deasserted_no_write");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
