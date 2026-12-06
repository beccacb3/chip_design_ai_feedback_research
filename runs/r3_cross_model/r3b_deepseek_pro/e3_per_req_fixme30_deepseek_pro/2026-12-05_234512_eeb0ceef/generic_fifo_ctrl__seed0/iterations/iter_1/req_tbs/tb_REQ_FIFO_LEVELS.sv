`timescale 1ns / 1ps

module tb_REQ_FIFO_LEVELS;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // DUT signals
    logic wclk;
    logic wrst_n;
    logic wen;
    logic wfull;
    logic walmost_full;
    logic mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk;
    logic rrst_n;
    logic ren;
    logic rempty;
    logic ralmost_empty;
    logic mem_ren;
    logic [AWIDTH:0] mem_raddr;

    // Testbench control
    integer write_count;
    integer read_count;
    integer expected_wck_level;
    integer expected_rck_level;
    integer i;

    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;

    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(EARLY_READ),
        .CLOCK_CROSSING(CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );

    // Task: Apply write reset
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge wclk);
        wrst_n = 1'b1;
        @(negedge wclk);
    endtask

    // Task: Apply read reset
    task automatic apply_read_reset();
        @(negedge rclk);
        rrst_n = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b1;
        @(negedge rclk);
    endtask

    // Task: Perform a single write operation
    task automatic do_write();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        write_count = write_count + 1;
    endtask

    // Task: Perform a single read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        read_count = read_count + 1;
    endtask

    // Task: Wait for write-domain synchronization to settle
    // The write domain needs to see the synchronized read pointer.
    // We wait enough write-clock cycles for the CDC path (2-stage sync
    // plus gray-to-binary conversion) to propagate.
    task automatic wait_write_sync();
        repeat(20) @(posedge wclk);
    endtask

    // Task: Wait for read-domain synchronization to settle
    // The read domain needs to see the synchronized write pointer.
    task automatic wait_read_sync();
        repeat(20) @(posedge rclk);
    endtask

    // Task: Wait for both domains to synchronize
    task automatic wait_sync();
        wait_write_sync();
        wait_read_sync();
    endtask

    // Task: Check write domain level via status signals
    task automatic check_write_level_zero();
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write level zero: wfull expected 0, got %b", wfull);
        end
        if (walmost_full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write level zero: walmost_full expected 0, got %b", walmost_full);
        end
    endtask

    // Task: Check write domain level non-zero
    task automatic check_write_level_nonzero(input integer level);
        if (level < RAM_DEPTH) begin
            if (wfull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write level %0d: wfull expected 0, got %b", level, wfull);
            end
        end else begin
            if (wfull !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write level %0d: wfull expected 1, got %b", level, wfull);
            end
        end
        if (level >= ALMOST_FULL_THRESH) begin
            if (walmost_full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write level %0d: walmost_full expected 1, got %b", level, walmost_full);
            end
        end else begin
            if (walmost_full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write level %0d: walmost_full expected 0, got %b", level, walmost_full);
            end
        end
    endtask

    // Task: Check read domain level zero
    task automatic check_read_level_zero();
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Read level zero: rempty expected 1, got %b", rempty);
        end
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Read level zero: ralmost_empty expected 1, got %b", ralmost_empty);
        end
    endtask

    // Task: Check read domain level non-zero
    task automatic check_read_level_nonzero(input integer level);
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Read level %0d: rempty expected 0, got %b", level, rempty);
        end
        if (level <= ALMOST_EMPTY_THRESH) begin
            if (ralmost_empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Read level %0d: ralmost_empty expected 1, got %b", level, ralmost_empty);
            end
        end else begin
            if (ralmost_empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Read level %0d: ralmost_empty expected 0, got %b", level, ralmost_empty);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk = 1'b0;
        rclk = 1'b0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        wen = 1'b0;
        ren = 1'b0;
        write_count = 0;
        read_count = 0;
        expected_wck_level = 0;
        expected_rck_level = 0;

        // Apply resets
        apply_write_reset();
        apply_read_reset();

        // After reset, both domains should show level 0
        wait_sync();
        $display("Checking initial levels after reset...");
        check_write_level_zero();
        check_read_level_zero();

        // Scenario: write_level_nonzero
        // Write 3 items, check write domain level becomes non-zero
        $display("Testing write_level_nonzero...");
        for (i = 0; i < 3; i = i + 1) begin
            do_write();
            expected_wck_level = expected_wck_level + 1;
            expected_rck_level = expected_rck_level + 1;
        end
        // Wait for write domain to see its own writes (immediate)
        // and read domain to see synchronized write pointer
        wait_sync();
        check_write_level_nonzero(expected_wck_level);
        check_read_level_nonzero(expected_rck_level);

        // Scenario: read_level_nonzero (already partially covered, but verify after reads)
        // Read 1 item, level should still be non-zero
        $display("Testing read_level_nonzero after partial read...");
        do_read();
        expected_wck_level = expected_wck_level - 1;
        expected_rck_level = expected_rck_level - 1;
        // Wait for read domain to see its own read (immediate)
        // and write domain to see synchronized read pointer
        wait_sync();
        check_write_level_nonzero(expected_wck_level);
        check_read_level_nonzero(expected_rck_level);

        // Scenario: read_level_zero
        // Read remaining items to empty FIFO
        $display("Testing read_level_zero...");
        while (expected_rck_level > 0) begin
            do_read();
            expected_wck_level = expected_wck_level - 1;
            expected_rck_level = expected_rck_level - 1;
        end
        wait_sync();
        check_write_level_zero();
        check_read_level_zero();

        // Scenario: write_level_zero (already verified after reset and after emptying)
        // Additional check: write one then read one, verify zero again
        $display("Testing write_level_zero after single write/read...");
        do_write();
        expected_wck_level = 1;
        expected_rck_level = 1;
        wait_sync();
        check_write_level_nonzero(expected_wck_level);
        check_read_level_nonzero(expected_rck_level);

        do_read();
        expected_wck_level = 0;
        expected_rck_level = 0;
        wait_sync();
        check_write_level_zero();
        check_read_level_zero();

        // Fill FIFO completely to test full condition
        $display("Testing write domain full condition...");
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            do_write();
            expected_wck_level = expected_wck_level + 1;
            expected_rck_level = expected_rck_level + 1;
        end
        wait_sync();
        check_write_level_nonzero(expected_wck_level);
        check_read_level_nonzero(expected_rck_level);

        // Empty FIFO completely
        $display("Testing read domain empty condition...");
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            do_read();
            expected_wck_level = expected_wck_level - 1;
            expected_rck_level = expected_rck_level - 1;
        end
        wait_sync();
        check_write_level_zero();
        check_read_level_zero();

        // Test almost full threshold
        $display("Testing almost full threshold...");
        for (i = 0; i < ALMOST_FULL_THRESH - 1; i = i + 1) begin
            do_write();
            expected_wck_level = expected_wck_level + 1;
            expected_rck_level = expected_rck_level + 1;
        end
        wait_sync();
        // Should not be almost full yet
        if (walmost_full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Almost full should be 0 at level %0d", expected_wck_level);
        end
        // One more write should trigger almost full
        do_write();
        expected_wck_level = expected_wck_level + 1;
        expected_rck_level = expected_rck_level + 1;
        wait_sync();
        if (walmost_full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Almost full should be 1 at level %0d", expected_wck_level);
        end

        // Test almost empty threshold
        $display("Testing almost empty threshold...");
        // Read down to ALMOST_EMPTY_THRESH + 1
        while (expected_rck_level > ALMOST_EMPTY_THRESH + 1) begin
            do_read();
            expected_wck_level = expected_wck_level - 1;
            expected_rck_level = expected_rck_level - 1;
        end
        wait_sync();
        // Should not be almost empty yet
        if (ralmost_empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Almost empty should be 0 at level %0d", expected_rck_level);
        end
        // One more read should trigger almost empty
        do_read();
        expected_wck_level = expected_wck_level - 1;
        expected_rck_level = expected_rck_level - 1;
        wait_sync();
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Almost empty should be 1 at level %0d", expected_rck_level);
        end

        $display("PASS: [REQ_FIFO_LEVELS]");
        $finish;
    end

endmodule
