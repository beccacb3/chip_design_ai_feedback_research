module tb_REQ_EMPTY_FLAG;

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
        // Wait for a rising edge, then apply stimulus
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

    // Task to perform a read operation and update expected state
    task automatic read();
        @(posedge clk);
        we  = 1'b0;
        re  = 1'b1;
        clr = 1'b0;
        @(posedge clk);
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
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s: empty flag mismatch. DUT=%b, Expected=%b",
                   scenario, empty, expected_empty);
        end
        if (expected_empty && (expected_wp != expected_rp || expected_gb != 1'b0)) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s: internal state inconsistent with empty. wp=%0d, rp=%0d, gb=%b",
                   scenario, expected_wp, expected_rp, expected_gb);
        end
    endtask

    // Task to check that read data matches expected
    task automatic check_read_data(string scenario);
        @(posedge clk);
        #1;
        if (dout !== expected_mem[expected_rp - 2'b01]) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s: read data mismatch. DUT=%h, Expected=%h",
                   scenario, dout, expected_mem[expected_rp - 2'b01]);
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
        check_read_data("fifo_is_empty_read_data");
        check_empty("fifo_is_empty_after_read");

        // ------------------------------------------------------------
        // Scenario: fifo_empty_with_read_attempt
        // Attempt to read from an empty FIFO. Empty flag must remain asserted.
        // ------------------------------------------------------------
        // FIFO is currently empty. Perform a read attempt.
        @(posedge clk);
        we  = 1'b0;
        re  = 1'b1;
        clr = 1'b0;
        @(posedge clk);
        re  = 1'b0;
        // Expected state should NOT change because read from empty is invalid.
        // The DUT specification does not explicitly state behavior on invalid read,
        // but empty flag must remain asserted. We check that empty is still 1.
        check_empty("fifo_empty_with_read_attempt");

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
        $finish;
    end

endmodule
