module tb_REQ_GRAY_BIT_MANAGEMENT;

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
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before reset check");
        end
        // Apply reset
        apply_reset();
        // After reset, FIFO should be empty (wp == rp, gb == 0)
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reset");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reset");
        end
        // Write one element and read it back to verify normal operation
        data = 8'hAA;
        write_fifo(data);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following reset");
        end
        read_fifo(rd_data);
        if (rd_data !== data) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch after reset and write/read");
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after read following reset");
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
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before clear check");
        end
        // Apply clear
        apply_clear();
        // After clear, FIFO should be empty (wp == rp, gb == 0)
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after clear");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after clear");
        end
        // Write one element and read it back to verify normal operation
        data = 8'h55;
        write_fifo(data);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following clear");
        end
        read_fifo(rd_data);
        if (rd_data !== data) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch after clear and write/read");
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after read following clear");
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
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after single write");
        end
        read_fifo(rd_data);
        if (rd_data !== data) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch on single read");
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading the only element");
        end
        // Verify that after becoming empty, we can write and read again correctly
        data = 8'h5A;
        write_fifo(data);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following empty state");
        end
        read_fifo(rd_data);
        if (rd_data !== data) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch on second write/read cycle");
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after second read");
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
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full after writing 4 elements");
        end
        // Read all 4 elements
        for (int i = 0; i < 4; i++) begin
            read_fifo(rd_data);
            if (rd_data !== (i + 10)) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch when reading all elements from full FIFO");
            end
        end
        // After reading all, FIFO should be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading all elements from full state");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reading all elements");
        end
        // Verify we can write and read again after becoming empty from full
        data = 8'hFF;
        write_fifo(data);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following empty-from-full state");
        end
        read_fifo(rd_data);
        if (rd_data !== data) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch after empty-from-full and write/read");
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after final read");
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
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after initial reset");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after initial reset");
        end

        // Run all checks
        check_gray_bit_cleared_on_reset();
        check_gray_bit_cleared_on_clear();
        check_gray_bit_cleared_on_read();

        // All checks passed
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        $finish;
    end

endmodule
