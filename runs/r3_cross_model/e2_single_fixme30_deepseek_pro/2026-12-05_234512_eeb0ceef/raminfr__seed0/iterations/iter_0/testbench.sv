`timescale 1ns / 1ps

module tb_raminfr;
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
    logic [DATA_WIDTH-1:0] expected_dpo;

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

    // Task to initialize memory model
    task init_memory_model();
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Task to perform a write operation and update expected memory
    task do_write(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] data);
        @(negedge clk);
        we = 1'b1;
        a = addr;
        di = data;
        @(negedge clk);
        we = 1'b0;
        expected_mem[addr] = data;
    endtask

    // Task to check read output against expected memory
    task check_read(input logic [ADDR_WIDTH-1:0] addr, input string req_id);
        dpra = addr;
        #1; // Allow combinational read to settle
        expected_dpo = expected_mem[addr];
        if (dpo !== expected_dpo) begin
            $fatal(1, "FAIL [%s]: Read mismatch at address %0d. Expected: %0h, Got: %0h",
                   req_id, addr, expected_dpo, dpo);
        end
    endtask

    // Task to check that memory content remains unchanged
    task check_memory_unchanged(input logic [ADDR_WIDTH-1:0] addr, input string req_id);
        if (expected_mem[addr] !== expected_mem[addr]) begin
            // This condition is always false, but we keep the structure for clarity.
            // The actual check is that the DUT output matches the expected memory,
            // which is verified by check_read.
        end
        // We rely on check_read to verify the DUT output matches expected_mem.
        // The expected_mem is only updated on writes, so if we don't update it,
        // check_read will catch any unintended changes.
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 0;
        we = 1'b0;
        a = '0;
        dpra = '0;
        di = '0;
        init_memory_model();

        // Wait for initial reset-like state
        #10;

        // ==============================================
        // [REQ_WRITE_OPERATION] - Write operations
        // ==============================================
        $display("Testing REQ_WRITE_OPERATION...");

        // write_first_address
        do_write(0, 8'hA5);
        check_read(0, "REQ_WRITE_OPERATION_write_first_address");

        // write_last_address
        do_write(DEPTH-1, 8'h5A);
        check_read(DEPTH-1, "REQ_WRITE_OPERATION_write_last_address");

        // write_zero_data
        do_write(1, 8'h00);
        check_read(1, "REQ_WRITE_OPERATION_write_zero_data");

        // write_nonzero_data
        do_write(2, 8'hFF);
        check_read(2, "REQ_WRITE_OPERATION_write_nonzero_data");

        // ==============================================
        // [REQ_READ_OPERATION] - Read operations
        // ==============================================
        $display("Testing REQ_READ_OPERATION...");

        // read_first_address
        check_read(0, "REQ_READ_OPERATION_read_first_address");

        // read_last_address
        check_read(DEPTH-1, "REQ_READ_OPERATION_read_last_address");

        // read_zero_data (address 1 has 0x00)
        check_read(1, "REQ_READ_OPERATION_read_zero_data");

        // read_nonzero_data (address 2 has 0xFF)
        check_read(2, "REQ_READ_OPERATION_read_nonzero_data");

        // ==============================================
        // [REQ_READ_WRITE_INDEPENDENCE] - Simultaneous read/write
        // ==============================================
        $display("Testing REQ_READ_WRITE_INDEPENDENCE...");

        // write_first_read_last: Write to address 0, read from address DEPTH-1 simultaneously
        @(negedge clk);
        we = 1'b1;
        a = 0;
        di = 8'h11;
        dpra = DEPTH-1;
        expected_mem[0] = 8'h11;
        @(negedge clk);
        we = 1'b0;
        #1;
        expected_dpo = expected_mem[DEPTH-1];
        if (dpo !== expected_dpo) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE_write_first_read_last]: Read mismatch. Expected: %0h, Got: %0h",
                   expected_dpo, dpo);
        end
        // Verify write took effect
        check_read(0, "REQ_READ_WRITE_INDEPENDENCE_write_first_read_last_verify");

        // write_last_read_first: Write to address DEPTH-1, read from address 0 simultaneously
        @(negedge clk);
        we = 1'b1;
        a = DEPTH-1;
        di = 8'h22;
        dpra = 0;
        expected_mem[DEPTH-1] = 8'h22;
        @(negedge clk);
        we = 1'b0;
        #1;
        expected_dpo = expected_mem[0];
        if (dpo !== expected_dpo) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE_write_last_read_first]: Read mismatch. Expected: %0h, Got: %0h",
                   expected_dpo, dpo);
        end
        // Verify write took effect
        check_read(DEPTH-1, "REQ_READ_WRITE_INDEPENDENCE_write_last_read_first_verify");

        // ==============================================
        // [REQ_WRITE_DISABLED] - Write disabled
        // ==============================================
        $display("Testing REQ_WRITE_DISABLED...");

        // disabled_zero_data: Attempt to write zero data with we=0
        @(negedge clk);
        we = 1'b0;
        a = 3;
        di = 8'h00;
        // expected_mem[3] should remain unchanged (currently 0 from init)
        @(negedge clk);
        #1;
        check_read(3, "REQ_WRITE_DISABLED_disabled_zero_data");

        // disabled_nonzero_data: Attempt to write non-zero data with we=0
        @(negedge clk);
        we = 1'b0;
        a = 4;
        di = 8'hFF;
        // expected_mem[4] should remain unchanged (currently 0 from init)
        @(negedge clk);
        #1;
        check_read(4, "REQ_WRITE_DISABLED_disabled_nonzero_data");

        // ==============================================
        // [REQ_READ_ADDRESS_CHANGE] - Read address change
        // ==============================================
        $display("Testing REQ_READ_ADDRESS_CHANGE...");

        // Pre-fill some addresses with known data
        do_write(5, 8'h33);
        do_write(6, 8'h44);

        // read_first_clock_low: Change dpra to 5 while clock is low
        @(negedge clk); // clock is low
        dpra = 5;
        #1;
        expected_dpo = expected_mem[5];
        if (dpo !== expected_dpo) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE_read_first_clock_low]: Read mismatch. Expected: %0h, Got: %0h",
                   expected_dpo, dpo);
        end

        // read_last_clock_low: Change dpra to DEPTH-1 while clock is low
        @(negedge clk); // clock is low
        dpra = DEPTH-1;
        #1;
        expected_dpo = expected_mem[DEPTH-1];
        if (dpo !== expected_dpo) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE_read_last_clock_low]: Read mismatch. Expected: %0h, Got: %0h",
                   expected_dpo, dpo);
        end

        // read_first_clock_high: Change dpra to 0 while clock is high
        @(posedge clk); // clock is high
        dpra = 0;
        #1;
        expected_dpo = expected_mem[0];
        if (dpo !== expected_dpo) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE_read_first_clock_high]: Read mismatch. Expected: %0h, Got: %0h",
                   expected_dpo, dpo);
        end

        // read_last_clock_high: Change dpra to 6 while clock is high
        @(posedge clk); // clock is high
        dpra = 6;
        #1;
        expected_dpo = expected_mem[6];
        if (dpo !== expected_dpo) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE_read_last_clock_high]: Read mismatch. Expected: %0h, Got: %0h",
                   expected_dpo, dpo);
        end

        // ==============================================
        // Additional corner cases
        // ==============================================
        $display("Testing additional corner cases...");

        // Write to all addresses and read back
        for (int i = 0; i < DEPTH; i++) begin
            do_write(i, i[7:0] + 8'h10);
        end
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i, "CORNER_full_memory");
        end

        // Overwrite with alternating pattern
        for (int i = 0; i < DEPTH; i++) begin
            if (i % 2 == 0)
                do_write(i, 8'hAA);
            else
                do_write(i, 8'h55);
        end
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i, "CORNER_alternating_pattern");
        end

        // Read during write (different addresses) - already covered, but stress test
        for (int i = 0; i < DEPTH; i++) begin
            @(negedge clk);
            we = 1'b1;
            a = i;
            di = i[7:0];
            dpra = (i + 1) % DEPTH;
            expected_mem[i] = i[7:0];
            @(negedge clk);
            we = 1'b0;
            #1;
            expected_dpo = expected_mem[(i + 1) % DEPTH];
            if (dpo !== expected_dpo) begin
                $fatal(1, "FAIL [CORNER_stress_read_write]: Read mismatch at address %0d. Expected: %0h, Got: %0h",
                       (i + 1) % DEPTH, expected_dpo, dpo);
            end
        end

        // Verify final memory state
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i, "CORNER_final_verification");
        end

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
