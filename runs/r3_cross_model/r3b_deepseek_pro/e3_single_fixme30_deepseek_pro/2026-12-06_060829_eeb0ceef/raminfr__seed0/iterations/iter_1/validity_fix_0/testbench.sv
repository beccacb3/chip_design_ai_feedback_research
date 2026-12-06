// Self-checking testbench for raminfr module
// Tests all specified behaviors and corner cases

module tb_raminfr;

    // DUT parameters (matching defaults)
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
    task automatic init_mem_model;
        integer i;
        begin
            for (i = 0; i < DEPTH; i = i + 1) begin
                expected_mem[i] = '0;
            end
        end
    endtask

    // Task to perform a write operation and update expected model
    task automatic do_write;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] data;
        begin
            @(negedge clk);
            we = 1'b1;
            a = addr;
            di = data;
            @(negedge clk);
            we = 1'b0;
            // Update expected memory after write
            expected_mem[addr] = data;
        end
    endtask

    // Task to check read output against expected memory
    task automatic check_read;
        input [ADDR_WIDTH-1:0] read_addr;
        input string context;
        begin
            expected_dpo = expected_mem[read_addr];
            #1; // Small delay for combinational output to settle
            if (dpo !== expected_dpo) begin
                $fatal(1, "FAIL: [%s] Read mismatch at address %0d. Expected: %0h, Got: %0h",
                       context, read_addr, expected_dpo, dpo);
            end
        end
    endtask

    // Task to set read address and check output
    task automatic set_read_check;
        input [ADDR_WIDTH-1:0] read_addr;
        input string context;
        begin
            dpra = read_addr;
            #1;
            check_read(read_addr, context);
        end
    endtask

    // Task to verify memory content unchanged after write disabled
    task automatic check_memory_unchanged;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] expected_val;
        input string context;
        begin
            // Check via read port
            dpra = addr;
            #1;
            if (dpo !== expected_val) begin
                $fatal(1, "FAIL: [%s] Memory at address %0d changed unexpectedly. Expected: %0h, Got: %0h",
                       context, addr, expected_val, dpo);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 0;
        we = 0;
        a = '0;
        dpra = '0;
        di = '0;
        init_mem_model();

        // Wait for initial stabilization
        #10;

        // =============================================
        // [REQ_WRITE_OPERATION] Write tests
        // =============================================

        // Test: write_first_address
        do_write(4'd0, 8'hA5);
        set_read_check(4'd0, "REQ_WRITE_OPERATION:write_first_address");

        // Test: write_last_address
        do_write(4'd15, 8'h5A);
        set_read_check(4'd15, "REQ_WRITE_OPERATION:write_last_address");

        // Test: write_zero_data
        do_write(4'd1, 8'h00);
        set_read_check(4'd1, "REQ_WRITE_OPERATION:write_zero_data");

        // Test: write_nonzero_data
        do_write(4'd2, 8'hFF);
        set_read_check(4'd2, "REQ_WRITE_OPERATION:write_nonzero_data");

        // =============================================
        // [REQ_READ_OPERATION] Read tests
        // =============================================

        // Test: read_first_address (already written with A5)
        set_read_check(4'd0, "REQ_READ_OPERATION:read_first_address");

        // Test: read_last_address (already written with 5A)
        set_read_check(4'd15, "REQ_READ_OPERATION:read_last_address");

        // Test: read_zero_data (already written with 00)
        set_read_check(4'd1, "REQ_READ_OPERATION:read_zero_data");

        // Test: read_nonzero_data (already written with FF)
        set_read_check(4'd2, "REQ_READ_OPERATION:read_nonzero_data");

        // =============================================
        // [REQ_READ_WRITE_INDEPENDENCE] Simultaneous read/write
        // =============================================

        // Test: write_first_read_last
        // Write to address 0 while reading from address 15
        @(negedge clk);
        we = 1'b1;
        a = 4'd0;
        di = 8'h3C;
        dpra = 4'd15;  // Read from last address (contains 5A)
        @(negedge clk);
        we = 1'b0;
        expected_mem[4'd0] = 8'h3C;
        #1;
        // Check that read output shows old data from address 15 during write
        if (dpo !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE:write_first_read_last] Read independence failed. Expected: 5A, Got: %0h", dpo);
        end
        // Verify write succeeded
        set_read_check(4'd0, "REQ_READ_WRITE_INDEPENDENCE:write_first_read_last_verify");

        // Test: write_last_read_first
        @(negedge clk);
        we = 1'b1;
        a = 4'd15;
        di = 8'hC3;
        dpra = 4'd0;  // Read from first address (contains 3C)
        @(negedge clk);
        we = 1'b0;
        expected_mem[4'd15] = 8'hC3;
        #1;
        if (dpo !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE:write_last_read_first] Read independence failed. Expected: 3C, Got: %0h", dpo);
        end
        set_read_check(4'd15, "REQ_READ_WRITE_INDEPENDENCE:write_last_read_first_verify");

        // =============================================
        // [REQ_WRITE_DISABLED] Write disabled tests
        // =============================================

        // Test: disabled_zero_data
        // Ensure we is low and attempt to write zero data
        @(negedge clk);
        we = 1'b0;
        a = 4'd3;
        di = 8'h00;
        @(negedge clk);
        // Memory at address 3 should remain unchanged (still 0 from init)
        check_memory_unchanged(4'd3, 8'h00, "REQ_WRITE_DISABLED:disabled_zero_data");

        // Test: disabled_nonzero_data
        // Ensure we is low and attempt to write non-zero data
        @(negedge clk);
        we = 1'b0;
        a = 4'd4;
        di = 8'hAA;
        @(negedge clk);
        // Memory at address 4 should remain unchanged (still 0 from init)
        check_memory_unchanged(4'd4, 8'h00, "REQ_WRITE_DISABLED:disabled_nonzero_data");

        // Additional check: write to address 5, then disable write and try to overwrite
        do_write(4'd5, 8'h55);
        @(negedge clk);
        we = 1'b0;
        a = 4'd5;
        di = 8'h99;
        @(negedge clk);
        check_memory_unchanged(4'd5, 8'h55, "REQ_WRITE_DISABLED:disabled_overwrite_attempt");

        // =============================================
        // [REQ_READ_ADDRESS_CHANGE] Read address change tests
        // =============================================

        // Write known data to addresses for testing
        do_write(4'd6, 8'h11);
        do_write(4'd7, 8'h22);
        do_write(4'd8, 8'h33);
        do_write(4'd9, 8'h44);

        // Test: read_first_clock_low (change dpra when clk is low)
        @(negedge clk); // clk is low
        dpra = 4'd6;
        #1;
        check_read(4'd6, "REQ_READ_ADDRESS_CHANGE:read_first_clock_low");

        // Test: read_last_clock_low
        @(negedge clk); // clk is low
        dpra = 4'd9;
        #1;
        check_read(4'd9, "REQ_READ_ADDRESS_CHANGE:read_last_clock_low");

        // Test: read_first_clock_high (change dpra when clk is high)
        @(posedge clk); // clk is high
        #1; // Small delay into high phase
        dpra = 4'd7;
        #1;
        check_read(4'd7, "REQ_READ_ADDRESS_CHANGE:read_first_clock_high");

        // Test: read_last_clock_high
        @(posedge clk); // clk is high
        #1;
        dpra = 4'd8;
        #1;
        check_read(4'd8, "REQ_READ_ADDRESS_CHANGE:read_last_clock_high");

        // Test rapid address changes without clock edges
        dpra = 4'd6;
        #1;
        check_read(4'd6, "REQ_READ_ADDRESS_CHANGE:rapid_change_1");
        dpra = 4'd7;
        #1;
        check_read(4'd7, "REQ_READ_ADDRESS_CHANGE:rapid_change_2");
        dpra = 4'd8;
        #1;
        check_read(4'd8, "REQ_READ_ADDRESS_CHANGE:rapid_change_3");
        dpra = 4'd9;
        #1;
        check_read(4'd9, "REQ_READ_ADDRESS_CHANGE:rapid_change_4");

        // =============================================
        // Additional corner case: Write to same address multiple times
        // =============================================
        do_write(4'd10, 8'h01);
        do_write(4'd10, 8'h02);
        do_write(4'd10, 8'h03);
        set_read_check(4'd10, "CORNER:multiple_writes_same_address");

        // =============================================
        // Additional corner case: Read from unwritten address
        // =============================================
        set_read_check(4'd11, "CORNER:read_unwritten_address");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
