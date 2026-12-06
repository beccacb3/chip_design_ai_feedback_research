// Testbench for REQ_CLEAR_OPERATION
// Verifies that clr resets wp, rp, gb to 0, making FIFO empty and ready.
module tb_REQ_CLEAR_OPERATION;

    // DUT parameters and signals
    localparam DW = 8;
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Instantiate DUT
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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Task: Apply reset (active-low)
    task automatic apply_reset();
        rst = 1'b0;          // Assert reset
        repeat (2) @(posedge clk);
        rst = 1'b1;          // Deassert reset
        @(posedge clk);
    endtask

    // Task: Wait for a number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task: Write data to FIFO
    task automatic write_fifo(input logic [DW:1] data);
        we = 1'b1;
        din = data;
        @(posedge clk);
        we = 1'b0;
    endtask

    // Task: Read data from FIFO
    task automatic read_fifo(output logic [DW:1] data);
        re = 1'b1;
        @(posedge clk);
        re = 1'b0;
        data = dout;
    endtask

    // Task: Check empty flag
    task automatic check_empty(input logic expected, input string scenario);
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: empty expected %b, got %b", scenario, expected, empty);
        end
    endtask

    // Task: Check full flag
    task automatic check_full(input logic expected, input string scenario);
        if (full !== expected) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: full expected %b, got %b", scenario, expected, full);
        end
    endtask

    // Task: Check dout value
    task automatic check_dout(input logic [DW:1] expected, input string scenario);
        if (dout !== expected) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: dout expected %h, got %h", scenario, expected, dout);
        end
    endtask

    // Task: Assert clear and wait for DUT to update
    task automatic assert_clear();
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);  // Wait for DUT outputs to reflect cleared state
    endtask

    // Task: Verify FIFO is in default state (empty, wp=0, rp=0, gb=0)
    // We can only observe empty flag and behavior. After clear, empty should be 1.
    // We also check that a write followed by a read works correctly, implying pointers reset.
    task automatic verify_clear_state(input string scenario);
        logic [DW:1] rd_data;
        // After clear, FIFO should be empty
        check_empty(1'b1, scenario);
        check_full(1'b0, scenario);
        // Write one value and read it back to confirm pointers are at 0
        write_fifo(8'hA5);
        check_empty(1'b0, scenario);
        read_fifo(rd_data);
        check_dout(8'hA5, scenario);
        check_empty(1'b1, scenario);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;          // Start with reset asserted (active-low)
        clr = 1'b0;
        din = '0;
        we = 1'b0;
        re = 1'b0;

        // Hold reset for a few cycles to ensure DUT initializes properly
        repeat (3) @(posedge clk);
        rst = 1'b1;          // Release reset
        @(posedge clk);

        // Verify post-reset state: FIFO should be empty
        check_empty(1'b1, "post_reset");
        check_full(1'b0, "post_reset");

        // =============================================
        // Scenario 1: clear_asserted
        // =============================================
        begin
            // Fill FIFO partially
            write_fifo(8'h11);
            write_fifo(8'h22);
            // Assert clear
            assert_clear();
            // Verify FIFO is cleared
            verify_clear_state("clear_asserted");
        end

        // =============================================
        // Scenario 2: clear_asserted_with_we
        // =============================================
        begin
            // Fill FIFO partially
            write_fifo(8'h33);
            write_fifo(8'h44);
            // Assert clear while we is also asserted
            we = 1'b1;
            din = 8'hFF;
            clr = 1'b1;
            @(posedge clk);
            clr = 1'b0;
            we = 1'b0;
            @(posedge clk);  // Wait for DUT outputs to reflect cleared state
            // Verify FIFO is cleared (clear should override write)
            verify_clear_state("clear_asserted_with_we");
        end

        // =============================================
        // Scenario 3: clear_asserted_with_re
        // =============================================
        begin
            // Fill FIFO partially
            write_fifo(8'h55);
            write_fifo(8'h66);
            // Assert clear while re is also asserted
            re = 1'b1;
            clr = 1'b1;
            @(posedge clk);
            clr = 1'b0;
            re = 1'b0;
            @(posedge clk);  // Wait for DUT outputs to reflect cleared state
            // Verify FIFO is cleared (clear should override read)
            verify_clear_state("clear_asserted_with_re");
        end

        // =============================================
        // Additional corner: clear when FIFO is full
        // =============================================
        begin
            // Fill FIFO completely
            write_fifo(8'h01);
            write_fifo(8'h02);
            write_fifo(8'h03);
            write_fifo(8'h04);
            check_full(1'b1, "full_before_clear_full");
            // Assert clear
            assert_clear();
            // Verify FIFO is cleared
            verify_clear_state("clear_when_full");
        end

        // =============================================
        // Additional corner: clear when FIFO is empty
        // =============================================
        begin
            // FIFO is already empty from previous test
            check_empty(1'b1, "empty_before_clear_empty");
            // Assert clear
            assert_clear();
            // Verify FIFO remains empty and functional
            verify_clear_state("clear_when_empty");
        end

        // =============================================
        // Additional corner: clear during consecutive cycles
        // =============================================
        begin
            write_fifo(8'h77);
            // Assert clear for two cycles
            clr = 1'b1;
            @(posedge clk);
            @(posedge clk);
            clr = 1'b0;
            @(posedge clk);  // Wait for DUT outputs to reflect cleared state
            verify_clear_state("clear_two_cycles");
        end

        // All tests passed
        $display("PASS: [REQ_CLEAR_OPERATION]");
        $finish;
    end

endmodule
