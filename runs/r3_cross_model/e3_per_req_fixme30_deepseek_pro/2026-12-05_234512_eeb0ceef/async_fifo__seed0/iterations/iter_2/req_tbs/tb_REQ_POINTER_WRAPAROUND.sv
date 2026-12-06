module tb_REQ_POINTER_WRAPAROUND;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Testbench signals
    reg             wr_clk;
    reg             wr_reset_n;
    reg             wr_en;
    reg  [W-1:0]    wr_data;
    wire            full;
    wire            afull;
    reg             rd_clk;
    reg             rd_reset_n;
    reg             rd_en;
    wire            empty;
    wire            aempty;
    wire [W-1:0]    rd_data;

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Clock generation
    always #5 wr_clk = ~wr_clk;   // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock (asymmetric for async behavior)

    // Expected data tracking
    reg [W-1:0] expected_data [0:DP-1];
    reg [AW:0]  expected_wr_ptr;   // binary write pointer
    reg [AW:0]  expected_rd_ptr;   // binary read pointer
    reg [AW:0]  expected_count;    // number of valid entries

    // Gray code conversion function
    function [AW:0] bin2gray(input [AW:0] bin);
        bin2gray = bin ^ (bin >> 1);
    endfunction

    function [AW:0] gray2bin(input [AW:0] gray);
        integer i;
        reg [AW:0] bin;
        bin[AW] = gray[AW];
        for (i = AW-1; i >= 0; i = i - 1) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        gray2bin = bin;
    endfunction

    // Task: reset both domains
    task automatic reset_all();
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = 8'h00;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1'b1;
        rd_reset_n = 1'b1;
        repeat(2) @(posedge wr_clk);
        repeat(2) @(posedge rd_clk);
        // Initialize expected state
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_count = 0;
    endtask

    // Task: write one word
    task automatic do_write(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1'b1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 1'b0;
        // Update expected state
        expected_data[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        expected_count = expected_count + 1;
    endtask

    // Task: read one word
    task automatic do_read();
        @(negedge rd_clk);
        rd_en = 1'b1;
        @(negedge rd_clk);
        rd_en = 1'b0;
        // Update expected state
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count = expected_count - 1;
    endtask

    // Task: wait for read data to settle and check
    task automatic check_read_data(input [W-1:0] exp_data);
        reg [W-1:0] captured;
        // Wait a few read cycles for synchronization and data to appear
        repeat(5) @(posedge rd_clk);
        captured = rd_data;
        if (captured !== exp_data) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch. Expected %h, got %h", exp_data, captured);
        end
    endtask

    // Task: wait for status signals to stabilize across clock domains
    task automatic wait_status_stable();
        integer i;
        // Wait enough cycles for double-flop synchronizers to propagate
        // and combinational logic to settle. Use 20 cycles of each clock
        // to be safe across all corner cases.
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge wr_clk);
        end
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge rd_clk);
        end
    endtask

    // Task: wait for empty to be asserted (post-reset stabilization)
    task automatic wait_until_empty();
        integer timeout;
        timeout = 0;
        while (empty !== 1'b1 && timeout < 1000) begin
            @(posedge rd_clk);
            timeout = timeout + 1;
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Timeout waiting for empty after reset");
        end
    endtask

    // Task: check full/empty/afull/aempty against expected count
    task automatic check_status();
        // Wait for status signals to settle across clock domains
        wait_status_stable();

        // Check full
        if (expected_count == DP) begin
            if (full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full not asserted when count=%0d (DP=%0d)", expected_count, DP);
            end
        end else begin
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full asserted when count=%0d (DP=%0d)", expected_count, DP);
            end
        end

        // Check empty
        if (expected_count == 0) begin
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty not asserted when count=%0d", expected_count);
            end
        end else begin
            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty asserted when count=%0d", expected_count);
            end
        end

        // Check afull (almost full when count >= DP-1)
        if (expected_count >= DP-1) begin
            if (afull !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull not asserted when count=%0d (DP=%0d)", expected_count, DP);
            end
        end else begin
            if (afull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull asserted when count=%0d (DP=%0d)", expected_count, DP);
            end
        end

        // Check aempty (almost empty when count <= 1)
        if (expected_count <= 1) begin
            if (aempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] aempty not asserted when count=%0d", expected_count);
            end
        end else begin
            if (aempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] aempty asserted when count=%0d", expected_count);
            end
        end
    endtask

    // Task: verify Gray code pointer conversion and wraparound
    task automatic verify_gray_wraparound();
        reg [AW:0] bin_val;
        reg [AW:0] gray_val;
        reg [AW:0] bin_back;
        integer i;

        // Test all possible pointer values (0 to 2^(AW+1)-1, but DP limits meaningful range)
        // We test up to 2*DP to cover wraparound
        for (i = 0; i < 2*DP; i = i + 1) begin
            bin_val = i[AW:0];
            gray_val = bin2gray(bin_val);
            bin_back = gray2bin(gray_val);
            if (bin_back !== bin_val) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Gray code conversion error: bin=%0d, gray=%0d, back=%0d", bin_val, gray_val, bin_back);
            end
        end
    endtask

    // ============================================
    // Test scenarios
    // ============================================
    initial begin
        wr_clk = 1'b0;
        rd_clk = 1'b0;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = 8'h00;

        // Verify Gray code conversion logic
        verify_gray_wraparound();

        // Scenario 1: write_count_normal
        // Write DP entries without wraparound, read them back
        $display("=== Scenario: write_count_normal ===");
        reset_all();
        wait_until_empty();  // Wait for DUT to fully settle after reset
        check_status();      // should be empty

        // Write DP entries
        do_write(8'hA1);
        do_write(8'hA2);
        do_write(8'hA3);
        do_write(8'hA4);
        check_status();  // should be full

        // Read back all entries
        do_read();
        check_read_data(8'hA1);
        do_read();
        check_read_data(8'hA2);
        do_read();
        check_read_data(8'hA3);
        do_read();
        check_read_data(8'hA4);
        check_status();  // should be empty

        // Scenario 2: write_count_wrapped
        // Write more than DP entries to cause pointer wraparound
        $display("=== Scenario: write_count_wrapped ===");
        reset_all();
        wait_until_empty();

        // Write DP+2 entries (will wrap around)
        do_write(8'hB1);
        do_write(8'hB2);
        do_write(8'hB3);
        do_write(8'hB4);  // full at this point
        // Now read two to make room
        do_read();
        check_read_data(8'hB1);
        do_read();
        check_read_data(8'hB2);
        // Now write two more (these will wrap around to lower addresses)
        do_write(8'hB5);
        do_write(8'hB6);
        check_status();  // should be full again

        // Read remaining: B3, B4, B5, B6
        do_read();
        check_read_data(8'hB3);
        do_read();
        check_read_data(8'hB4);
        do_read();
        check_read_data(8'hB5);
        do_read();
        check_read_data(8'hB6);
        check_status();  // should be empty

        // Scenario 3: read_count_normal
        // Fill FIFO, then read all without wraparound on read side
        $display("=== Scenario: read_count_normal ===");
        reset_all();
        wait_until_empty();

        do_write(8'hC1);
        do_write(8'hC2);
        do_write(8'hC3);
        do_write(8'hC4);
        check_status();  // full

        do_read();
        check_read_data(8'hC1);
        do_read();
        check_read_data(8'hC2);
        do_read();
        check_read_data(8'hC3);
        do_read();
        check_read_data(8'hC4);
        check_status();  // empty

        // Scenario 4: read_count_wrapped
        // Cause read pointer to wrap around
        $display("=== Scenario: read_count_wrapped ===");
        reset_all();
        wait_until_empty();

        // Write 4, read 2, write 2, read 4 (causes read pointer wrap)
        do_write(8'hD1);
        do_write(8'hD2);
        do_write(8'hD3);
        do_write(8'hD4);
        check_status();  // full

        do_read();
        check_read_data(8'hD1);
        do_read();
        check_read_data(8'hD2);
        // Now write two more (write pointer wraps)
        do_write(8'hD5);
        do_write(8'hD6);
        check_status();  // full

        // Read all 4: D3, D4, D5, D6 (read pointer will wrap)
        do_read();
        check_read_data(8'hD3);
        do_read();
        check_read_data(8'hD4);
        do_read();
        check_read_data(8'hD5);
        do_read();
        check_read_data(8'hD6);
        check_status();  // empty

        // Additional corner: write and read interleaved with wraparound
        $display("=== Scenario: interleaved_wraparound ===");
        reset_all();
        wait_until_empty();

        // Write 3, read 1, write 2 (wraps write), read 4 (wraps read)
        do_write(8'hE1);
        do_write(8'hE2);
        do_write(8'hE3);
        do_read();
        check_read_data(8'hE1);
        do_write(8'hE4);
        do_write(8'hE5);  // write pointer wrapped
        check_status();  // full (4 entries: E2,E3,E4,E5)

        do_read();
        check_read_data(8'hE2);
        do_read();
        check_read_data(8'hE3);
        do_read();
        check_read_data(8'hE4);
        do_read();
        check_read_data(8'hE5);
        check_status();  // empty

        // Verify occupancy count across wraparound by checking afull/aempty transitions
        $display("=== Scenario: occupancy_thresholds_wraparound ===");
        reset_all();
        wait_until_empty();

        // Write 3 entries (count=3, should be afull since DP-1=3)
        do_write(8'hF1);
        do_write(8'hF2);
        do_write(8'hF3);
        check_status();  // afull should be asserted, aempty deasserted

        // Read 2 (count=1, should be aempty)
        do_read();
        check_read_data(8'hF1);
        do_read();
        check_read_data(8'hF2);
        check_status();  // aempty asserted, afull deasserted

        // Write 3 more (wraparound, count=4, full)
        do_write(8'hF4);
        do_write(8'hF5);
        do_write(8'hF6);
        check_status();  // full, afull asserted

        // Read all
        do_read();
        check_read_data(8'hF3);
        do_read();
        check_read_data(8'hF4);
        do_read();
        check_read_data(8'hF5);
        do_read();
        check_read_data(8'hF6);
        check_status();  // empty, aempty asserted

        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        $finish;
    end

endmodule
