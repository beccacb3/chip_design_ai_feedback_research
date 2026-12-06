`timescale 1ns / 1ps

module tb_raminfr;

    // DUT parameters (matching the actual DUT defaults)
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH      = 16;

    // Testbench signals
    logic                        clk;
    logic                        we;
    logic [ADDR_WIDTH-1:0]       a;
    logic [ADDR_WIDTH-1:0]       dpra;
    logic [DATA_WIDTH-1:0]       di;
    wire  [DATA_WIDTH-1:0]       dpo;

    // Expected memory model
    logic [DATA_WIDTH-1:0]       mem_model [0:DEPTH-1];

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

    // -------------------------------------------------------------------------
    // Helper tasks
    // -------------------------------------------------------------------------

    // Initialize memory model to unknown state, then write zeros via DUT
    task automatic init_mem_model;
        integer i;
        // Initialize model to all zeros (we will write zeros through DUT to match)
        for (i = 0; i < DEPTH; i = i + 1) begin
            mem_model[i] = 8'h00;
        end
    endtask

    // Perform a write operation and update expected model
    task automatic do_write;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] data;
        @(negedge clk);  // drive away from posedge
        we  = 1'b1;
        a   = addr;
        di  = data;
        @(negedge clk);  // wait for posedge to sample
        we  = 1'b0;
        // Update expected model
        mem_model[addr] = data;
    endtask

    // Check read output against expected model
    task automatic check_read;
        input [ADDR_WIDTH-1:0] addr;
        input string           context;
        logic [DATA_WIDTH-1:0] expected;
        expected = mem_model[addr];
        // Allow a small propagation delay for combinational read
        #1;
        if (dpo !== expected) begin
            $fatal(1, "FAIL [%s]: Read mismatch at addr %0d. Expected %0h, got %0h",
                   context, addr, expected, dpo);
        end
    endtask

    // -------------------------------------------------------------------------
    // Main test sequence
    // -------------------------------------------------------------------------
    initial begin
        // Initialize
        clk  = 1'b0;
        we   = 1'b0;
        a    = '0;
        dpra = '0;
        di   = '0;
        init_mem_model();

        // Wait a few cycles for initialization
        repeat(2) @(posedge clk);

        // =====================================================================
        // [REQ_WRITE_OPERATION] - Write operations
        // =====================================================================

        // write_first_address
        do_write(4'd0, 8'hA5);
        check_read(4'd0, "REQ_WRITE_OPERATION: write_first_address");

        // write_last_address
        do_write(4'd15, 8'h5A);
        check_read(4'd15, "REQ_WRITE_OPERATION: write_last_address");

        // write_zero_data
        do_write(4'd1, 8'h00);
        check_read(4'd1, "REQ_WRITE_OPERATION: write_zero_data");

        // write_nonzero_data
        do_write(4'd2, 8'hFF);
        check_read(4'd2, "REQ_WRITE_OPERATION: write_nonzero_data");

        // =====================================================================
        // [REQ_READ_OPERATION] - Read operations (continuous availability)
        // =====================================================================

        // read_first_address
        dpra = 4'd0;
        check_read(4'd0, "REQ_READ_OPERATION: read_first_address");

        // read_last_address
        dpra = 4'd15;
        check_read(4'd15, "REQ_READ_OPERATION: read_last_address");

        // read_zero_data
        dpra = 4'd1;
        check_read(4'd1, "REQ_READ_OPERATION: read_zero_data");

        // read_nonzero_data
        dpra = 4'd2;
        check_read(4'd2, "REQ_READ_OPERATION: read_nonzero_data");

        // =====================================================================
        // [REQ_READ_WRITE_INDEPENDENCE] - Simultaneous read/write at different
        // addresses
        // =====================================================================

        // write_first_read_last: write to addr 0, read from addr 15 simultaneously
        @(negedge clk);
        we   = 1'b1;
        a    = 4'd0;
        di   = 8'h3C;
        dpra = 4'd15;
        @(negedge clk);
        we   = 1'b0;
        mem_model[4'd0] = 8'h3C;
        check_read(4'd15, "REQ_READ_WRITE_INDEPENDENCE: write_first_read_last");

        // write_last_read_first: write to addr 15, read from addr 0 simultaneously
        @(negedge clk);
        we   = 1'b1;
        a    = 4'd15;
        di   = 8'hC3;
        dpra = 4'd0;
        @(negedge clk);
        we   = 1'b0;
        mem_model[4'd15] = 8'hC3;
        check_read(4'd0, "REQ_READ_WRITE_INDEPENDENCE: write_last_read_first");

        // =====================================================================
        // [REQ_WRITE_DISABLED] - Write enable low, memory unchanged
        // =====================================================================

        // disabled_zero_data
        @(negedge clk);
        we   = 1'b0;
        a    = 4'd3;
        di   = 8'h00;
        dpra = 4'd3;
        @(negedge clk);
        // mem_model[3] should remain 0 (initial value)
        check_read(4'd3, "REQ_WRITE_DISABLED: disabled_zero_data");

        // disabled_nonzero_data
        @(negedge clk);
        we   = 1'b0;
        a    = 4'd0;
        di   = 8'hFF;  // attempt to overwrite addr 0
        dpra = 4'd0;
        @(negedge clk);
        // mem_model[0] should still be 8'h3C from previous write
        check_read(4'd0, "REQ_WRITE_DISABLED: disabled_nonzero_data");

        // =====================================================================
        // [REQ_READ_ADDRESS_CHANGE] - Read address change without clock edge
        // =====================================================================

        // read_first_clock_low: change dpra while clk is low
        clk = 1'b0;
        #1;
        dpra = 4'd0;
        #1;
        check_read(4'd0, "REQ_READ_ADDRESS_CHANGE: read_first_clock_low");

        // read_last_clock_low: change dpra while clk is low
        dpra = 4'd15;
        #1;
        check_read(4'd15, "REQ_READ_ADDRESS_CHANGE: read_last_clock_low");

        // read_first_clock_high: change dpra while clk is high
        clk = 1'b1;
        #1;
        dpra = 4'd0;
        #1;
        check_read(4'd0, "REQ_READ_ADDRESS_CHANGE: read_first_clock_high");

        // read_last_clock_high: change dpra while clk is high
        dpra = 4'd15;
        #1;
        check_read(4'd15, "REQ_READ_ADDRESS_CHANGE: read_last_clock_high");

        // =====================================================================
        // All tests passed
        // =====================================================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
