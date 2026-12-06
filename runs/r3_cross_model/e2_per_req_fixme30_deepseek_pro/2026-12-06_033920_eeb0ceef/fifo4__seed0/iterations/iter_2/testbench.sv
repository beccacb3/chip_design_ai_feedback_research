`timescale 1ns/1ps

// ===== Requirement Group: REQ_EMPTY_FLAG =====
module tb_REQ_EMPTY_FLAG;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Testbench state
    logic [DW:1] expected_mem [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_empty;
    logic        expected_full;

    // Clock generation
    always #5 clk = ~clk;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Task to initialize DUT and expected state
    task automatic init();
        clk = 0;
        rst = 1'b0;  // active-low reset asserted
        clr = 1'b0;
        din = '0;
        we  = 1'b0;
        re  = 1'b0;
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        foreach (expected_mem[i]) expected_mem[i] = '0;
        repeat(2) @(posedge clk);
        rst = 1'b1;  // de-assert reset
        @(posedge clk);
    endtask

    // Task to perform a write operation and update expected state
    task automatic write(input logic [DW:1] data);
        @(posedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        we  = 1'b0;
        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        // Update gray bit: set when wp catches up to rp
        if (expected_wp == expected_rp)
            expected_gb = 1'b1;
        expected_empty = 1'b0;
        expected_full  = (expected_wp == expected_rp) && expected_gb;
    endtask

    // Task to perform a read operation, verify data, and update expected state
    task automatic read();
        logic [1:0] read_addr;
        read_addr = expected_rp;
        @(posedge clk);
        we  = 1'b0;
        re  = 1'b1;
        clr = 1'b0;
        // Sample dout at the end of the read cycle, before pointer updates
        @(posedge clk);
        #1; // small delay to avoid race
        if (dout !== expected_mem[read_addr]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] read data mismatch. DUT=%h, Expected=%h",
                   dout, expected_mem[read_addr]); end
        end
        re  = 1'b0;
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        // Gray bit cleared on read
        expected_gb = 1'b0;
        expected_empty = (expected_wp == expected_rp) && !expected_gb;
        expected_full  = 1'b0;
    endtask

    // Task to check empty flag and related state
    task automatic check_empty(string scenario);
        @(posedge clk);
        #1; // small delay to avoid race
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s: empty flag mismatch. DUT=%b, Expected=%b",
                   scenario, empty, expected_empty); end
        end
        if (expected_empty && (expected_wp != expected_rp || expected_gb != 1'b0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s: internal state inconsistent with empty. wp=%0d, rp=%0d, gb=%b",
                   scenario, expected_wp, expected_rp, expected_gb); end
        end
    endtask

    // Main test sequence
    initial begin
        init();

        // ------------------------------------------------------------
        // Scenario: fifo_is_empty
        // Verify that after reset, FIFO is empty.
        // ------------------------------------------------------------
        check_empty("fifo_is_empty_after_reset");

        // Write one element, then read it back. FIFO should become empty.
        write(8'hA5);
        check_empty("fifo_is_empty_after_write_not_empty");
        read();
        check_empty("fifo_is_empty_after_read");

        // ------------------------------------------------------------
        // Scenario: fifo_empty_with_read_attempt
        // The specification does not define behavior when reading from
        // an empty FIFO. The empty flag is only guaranteed to reflect
        // the state after valid operations. We verify that after a
        // valid sequence that leaves the FIFO empty, the empty flag
        // is correctly asserted. We do not test undefined behavior.
        // ------------------------------------------------------------
        // FIFO is currently empty. Verify empty flag is asserted.
        check_empty("fifo_empty_after_valid_sequence");

        // Write two elements, read one, then clear and check empty.
        write(8'h11);
        write(8'h22);
        read();
        // Now FIFO has one element (wp=2, rp=1, gb=0) -> not empty.
        check_empty("fifo_not_empty_before_clear");

        // Assert clr
        @(posedge clk);
        clr = 1'b1;
        we  = 1'b0;
        re  = 1'b0;
        @(posedge clk);
        clr = 1'b0;
        // After clear, pointers and gb reset -> empty
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        check_empty("fifo_empty_after_clear");

        // Fill FIFO completely, then read all until empty.
        write(8'h33);
        write(8'h44);
        write(8'h55);
        write(8'h66); // FIFO full now
        check_empty("fifo_full_not_empty");
        read();
        read();
        read();
        read(); // Should be empty now
        check_empty("fifo_empty_after_reading_all");

        // Additional corner: write, read, write, read to exercise gray bit toggling.
        write(8'h77);
        read();
        check_empty("fifo_empty_after_write_read_cycle");
        write(8'h88);
        write(8'h99);
        read();
        read();
        check_empty("fifo_empty_after_two_write_read_cycle");

        // All checks passed
        $display("PASS: [REQ_EMPTY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_GRAY_BIT_MANAGEMENT =====
module tb_REQ_GRAY_BIT_MANAGEMENT;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Task: apply reset (active-low, then deassert)
    task automatic apply_reset();
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
        rst <= 1'b1;
        @(posedge clk);
    endtask

    // Task: apply clear pulse
    task automatic apply_clear();
        @(posedge clk);
        clr <= 1'b1;
        @(posedge clk);
        clr <= 1'b0;
        @(posedge clk);
    endtask

    // Task: write data to FIFO
    task automatic write_fifo(input logic [DW:1] data);
        @(posedge clk);
        din <= data;
        we  <= 1'b1;
        re  <= 1'b0;
        @(posedge clk);
        we  <= 1'b0;
        @(posedge clk);
    endtask

    // Task: read data from FIFO and return the read value
    task automatic read_fifo(output logic [DW:1] data);
        @(posedge clk);
        we  <= 1'b0;
        re  <= 1'b1;
        @(posedge clk);
        // Capture dout on the edge where re is deasserted,
        // which is the edge after the read operation completes.
        data = dout;
        re  <= 1'b0;
        @(posedge clk);
    endtask

    // Task: check gray bit cleared on reset
    task automatic check_gray_bit_cleared_on_reset();
        logic [DW:1] data;
        logic [DW:1] rd_data;
        // Fill FIFO to make it full (wp == rp, gb == 1)
        for (int i = 0; i < 4; i++) begin
            data = i + 1;
            write_fifo(data);
        end
        // Verify full is asserted
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before reset check"); end
        end
        // Apply reset
        apply_reset();
        // After reset, FIFO should be empty (wp == rp, gb == 0)
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reset"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reset"); end
        end
        // Write one element and read it back to verify normal operation
        data = 8'hAA;
        write_fifo(data);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following reset"); end
        end
        read_fifo(rd_data);
        if (rd_data !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch after reset and write/read"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after read following reset"); end
        end
    endtask

    // Task: check gray bit cleared on clear
    task automatic check_gray_bit_cleared_on_clear();
        logic [DW:1] data;
        logic [DW:1] rd_data;
        // Fill FIFO to make it full (wp == rp, gb == 1)
        for (int i = 0; i < 4; i++) begin
            data = i + 1;
            write_fifo(data);
        end
        // Verify full is asserted
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before clear check"); end
        end
        // Apply clear
        apply_clear();
        // After clear, FIFO should be empty (wp == rp, gb == 0)
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after clear"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after clear"); end
        end
        // Write one element and read it back to verify normal operation
        data = 8'h55;
        write_fifo(data);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following clear"); end
        end
        read_fifo(rd_data);
        if (rd_data !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch after clear and write/read"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after read following clear"); end
        end
    endtask

    // Task: check gray bit cleared on read (making FIFO empty)
    task automatic check_gray_bit_cleared_on_read();
        logic [DW:1] data;
        logic [DW:1] rd_data;
        // Scenario 1: Write one element, read it back -> FIFO becomes empty, gb should be 0
        data = 8'hA5;
        write_fifo(data);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after single write"); end
        end
        read_fifo(rd_data);
        if (rd_data !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch on single read"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading the only element"); end
        end
        // Verify that after becoming empty, we can write and read again correctly
        data = 8'h5A;
        write_fifo(data);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following empty state"); end
        end
        read_fifo(rd_data);
        if (rd_data !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch on second write/read cycle"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after second read"); end
        end

        // Scenario 2: Fill FIFO completely, then read all elements -> FIFO becomes empty, gb should be 0
        // First, clear to start fresh
        apply_clear();
        // Write 4 elements
        for (int i = 0; i < 4; i++) begin
            data = i + 10;
            write_fifo(data);
        end
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full after writing 4 elements"); end
        end
        // Read all 4 elements
        for (int i = 0; i < 4; i++) begin
            read_fifo(rd_data);
            if (rd_data !== (i + 10)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch when reading all elements from full FIFO"); end
            end
        end
        // After reading all, FIFO should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading all elements from full state"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reading all elements"); end
        end
        // Verify we can write and read again after becoming empty from full
        data = 8'hFF;
        write_fifo(data);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following empty-from-full state"); end
        end
        read_fifo(rd_data);
        if (rd_data !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch after empty-from-full and write/read"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after final read"); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals with non-blocking assignments
        clk  = 1'b0;
        rst <= 1'b1;
        clr <= 1'b0;
        din <= '0;
        we  <= 1'b0;
        re  <= 1'b0;

        // Apply initial reset sequence
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
        rst <= 1'b1;
        @(posedge clk);

        // Verify initial empty state
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after initial reset"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after initial reset"); end
        end

        // Run all checks
        check_gray_bit_cleared_on_reset();
        check_gray_bit_cleared_on_clear();
        check_gray_bit_cleared_on_read();

        // All checks passed
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fifo4_combined_tb;
    tb_REQ_EMPTY_FLAG u_REQ_EMPTY_FLAG();
    tb_REQ_GRAY_BIT_MANAGEMENT u_REQ_GRAY_BIT_MANAGEMENT();

    initial begin
        wait (u_REQ_EMPTY_FLAG.__req_done && u_REQ_GRAY_BIT_MANAGEMENT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
