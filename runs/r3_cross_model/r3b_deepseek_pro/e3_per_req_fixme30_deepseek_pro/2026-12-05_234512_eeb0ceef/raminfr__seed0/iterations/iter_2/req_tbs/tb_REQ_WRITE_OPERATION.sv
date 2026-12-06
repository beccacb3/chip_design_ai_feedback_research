module tb_REQ_WRITE_OPERATION;

    // DUT parameters (matching the default values from the specification)
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH      = 16;

    // Testbench signals
    logic                        clk;
    logic                        we;
    logic [ADDR_WIDTH-1:0]       a;
    logic [ADDR_WIDTH-1:0]       dpra;
    logic [DATA_WIDTH-1:0]       di;
    logic [DATA_WIDTH-1:0]       dpo;

    // Expected memory model
    logic [DATA_WIDTH-1:0]       expected_ram [0:DEPTH-1];

    // Clock generation
    always #5 clk = ~clk;  // 10ns period

    // DUT instantiation
    raminfr #(
        .addr_width(ADDR_WIDTH),
        .data_width(DATA_WIDTH),
        .depth(DEPTH)
    ) dut (
        .clk  (clk),
        .we   (we),
        .a    (a),
        .dpra (dpra),
        .di   (di),
        .dpo  (dpo)
    );

    // Task to perform a write operation and update the expected memory model
    task automatic do_write;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] data;
    begin
        // Drive write signals
        we <= 1'b1;
        a  <= addr;
        di <= data;
        // Wait for the rising edge of the clock
        @(posedge clk);
        // Deassert write enable after the edge
        we <= 1'b0;
        // Update expected memory
        expected_ram[addr] = data;
    end
    endtask

    // Task to check the read data against the expected memory model
    task automatic check_read;
        input [ADDR_WIDTH-1:0] addr;
        input [7:0]            context_id;
        reg   [DATA_WIDTH-1:0] expected_data;
        reg   [255:0]          context_str;
    begin
        // Drive the read address
        dpra <= addr;
        // Allow combinational read to propagate (small delay)
        #1;
        expected_data = expected_ram[addr];
        if (dpo !== expected_data) begin
            // Map context_id to a descriptive string
            case (context_id)
                8'd0:  context_str = "write_first_address";
                8'd1:  context_str = "write_last_address";
                8'd2:  context_str = "write_zero_data";
                8'd3:  context_str = "write_nonzero_data";
                8'd4:  context_str = "write_no_aliasing_check (addr 3)";
                8'd5:  context_str = "write_no_aliasing_check (addr 15)";
                8'd6:  context_str = "back_to_back_writes (final value)";
                8'd7:  context_str = "write_disabled_check";
                default: context_str = "unknown_context";
            endcase
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %0s - Read mismatch at address %0d. Expected: %0h, Got: %0h",
                   context_str, addr, expected_data, dpo);
        end
    end
    endtask

    // Task to initialize the memory model to a known state
    task automatic init_memory;
        integer i;
    begin
        for (i = 0; i < DEPTH; i = i + 1) begin
            expected_ram[i] = '0;
        end
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk  = 1'b0;
        we   = 1'b0;
        a    = '0;
        dpra = '0;
        di   = '0;

        // Initialize expected memory
        init_memory();

        // Wait a few cycles for initialization
        repeat(2) @(posedge clk);

        // ------------------------------------------------------------
        // Test 1: write_first_address
        // ------------------------------------------------------------
        $display("Running: write_first_address");
        do_write(4'd0, 8'hA5);
        check_read(4'd0, 8'd0);

        // ------------------------------------------------------------
        // Test 2: write_last_address
        // ------------------------------------------------------------
        $display("Running: write_last_address");
        do_write(4'd15, 8'h5A);
        check_read(4'd15, 8'd1);

        // ------------------------------------------------------------
        // Test 3: write_zero_data
        // ------------------------------------------------------------
        $display("Running: write_zero_data");
        // Write zero to an address that previously had non-zero data
        do_write(4'd0, 8'h00);
        check_read(4'd0, 8'd2);

        // ------------------------------------------------------------
        // Test 4: write_nonzero_data
        // ------------------------------------------------------------
        $display("Running: write_nonzero_data");
        // Write non-zero to an address that currently has zero
        do_write(4'd7, 8'hFF);
        check_read(4'd7, 8'd3);

        // ------------------------------------------------------------
        // Additional corner case: Write to an address and verify
        // that other addresses are not affected (no aliasing)
        // ------------------------------------------------------------
        $display("Running: write_no_aliasing_check");
        // Address 3 should still be zero (never written)
        check_read(4'd3, 8'd4);
        // Address 15 should still hold 0x5A from earlier write
        check_read(4'd15, 8'd5);

        // ------------------------------------------------------------
        // Additional corner case: Back-to-back writes to the same address
        // ------------------------------------------------------------
        $display("Running: back_to_back_writes");
        do_write(4'd10, 8'h11);
        do_write(4'd10, 8'h22);
        check_read(4'd10, 8'd6);

        // ------------------------------------------------------------
        // Additional corner case: Write with we=0 should not change memory
        // ------------------------------------------------------------
        $display("Running: write_disabled_check");
        // Set up a write but keep we=0
        we <= 1'b0;
        a  <= 4'd5;
        di <= 8'h99;
        @(posedge clk);
        // Address 5 should still be zero (never written)
        check_read(4'd5, 8'd7);

        // All tests passed
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
