module tb_REQ_FIFO_LEVELS;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // CDC synchronizer depth (typical 2-stage synchronizer)
    localparam CDC_SYNC_STAGES = 2;

    // Testbench signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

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

    // Clock generation
    always #5 wclk = ~wclk;  // 100 MHz write clock
    always #7 rclk = ~rclk;  // ~71.4 MHz read clock

    // Expected state tracking
    reg [AWIDTH:0] expected_wr_ptr;
    reg [AWIDTH:0] expected_rd_ptr;

    // CDC pipeline models for synchronized pointers
    // Write domain: synchronized read pointer pipeline
    reg [AWIDTH:0] rd_ptr_sync_pipeline [0:CDC_SYNC_STAGES];
    // Read domain: synchronized write pointer pipeline
    reg [AWIDTH:0] wr_ptr_sync_pipeline [0:CDC_SYNC_STAGES];

    integer write_count;
    integer read_count;
    integer i;

    // Task to apply write reset
    task automatic apply_write_reset();
        wrst_n = 1'b0;
        @(negedge wclk);
        wrst_n = 1'b1;
        @(negedge wclk);
    endtask

    // Task to apply read reset
    task automatic apply_read_reset();
        rrst_n = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b1;
        @(negedge rclk);
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        write_count = write_count + 1;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        read_count = read_count + 1;
    endtask

    // Task to advance CDC pipeline by one write clock cycle
    task automatic advance_wclk_cdc_pipeline();
        integer j;
        begin
            // Shift pipeline: stage N gets stage N-1, stage 0 gets current expected_rd_ptr
            for (j = CDC_SYNC_STAGES; j > 0; j = j - 1) begin
                rd_ptr_sync_pipeline[j] = rd_ptr_sync_pipeline[j-1];
            end
            rd_ptr_sync_pipeline[0] = expected_rd_ptr;
        end
    endtask

    // Task to advance CDC pipeline by one read clock cycle
    task automatic advance_rclk_cdc_pipeline();
        integer j;
        begin
            // Shift pipeline: stage N gets stage N-1, stage 0 gets current expected_wr_ptr
            for (j = CDC_SYNC_STAGES; j > 0; j = j - 1) begin
                wr_ptr_sync_pipeline[j] = wr_ptr_sync_pipeline[j-1];
            end
            wr_ptr_sync_pipeline[0] = expected_wr_ptr;
        end
    endtask

    // Task to wait for full CDC synchronization
    // Advances both pipelines for enough cycles to propagate through all stages
    task automatic wait_for_sync();
        integer k;
        begin
            // Advance write domain pipeline for CDC_SYNC_STAGES+1 cycles
            for (k = 0; k <= CDC_SYNC_STAGES; k = k + 1) begin
                @(negedge wclk);
                advance_wclk_cdc_pipeline();
            end
            // Advance read domain pipeline for CDC_SYNC_STAGES+1 cycles
            for (k = 0; k <= CDC_SYNC_STAGES; k = k + 1) begin
                @(negedge rclk);
                advance_rclk_cdc_pipeline();
            end
        end
    endtask

    // Function to get current synchronized read pointer in write domain
    function [AWIDTH:0] get_synced_rd_ptr();
        begin
            get_synced_rd_ptr = rd_ptr_sync_pipeline[CDC_SYNC_STAGES];
        end
    endfunction

    // Function to get current synchronized write pointer in read domain
    function [AWIDTH:0] get_synced_wr_ptr();
        begin
            get_synced_wr_ptr = wr_ptr_sync_pipeline[CDC_SYNC_STAGES];
        end
    endfunction

    // Function to calculate expected write domain level using synchronized read pointer
    function integer calc_write_level(input [AWIDTH:0] wr_ptr, input [AWIDTH:0] rd_ptr_sync);
        reg [AWIDTH:0] diff;
        begin
            if (wr_ptr >= rd_ptr_sync)
                diff = wr_ptr - rd_ptr_sync;
            else
                diff = (RAM_DEPTH + wr_ptr) - rd_ptr_sync;
            calc_write_level = diff;
        end
    endfunction

    // Function to calculate expected read domain level using synchronized write pointer
    function integer calc_read_level(input [AWIDTH:0] wr_ptr_sync, input [AWIDTH:0] rd_ptr);
        reg [AWIDTH:0] diff;
        begin
            if (wr_ptr_sync >= rd_ptr)
                diff = wr_ptr_sync - rd_ptr;
            else
                diff = (RAM_DEPTH + wr_ptr_sync) - rd_ptr;
            calc_read_level = diff;
        end
    endfunction

    // Task to check write domain level zero
    task automatic check_write_level_zero();
        integer expected_level;
        reg [AWIDTH:0] synced_rd;
        begin
            synced_rd = get_synced_rd_ptr();
            expected_level = calc_write_level(expected_wr_ptr, synced_rd);
            if (expected_level != 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write level should be zero but expected_level=%0d", expected_level);
            end
            if (wfull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] wfull should be 0 when write level is zero");
            end
            if (walmost_full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] walmost_full should be 0 when write level is zero");
            end
        end
    endtask

    // Task to check write domain level nonzero
    task automatic check_write_level_nonzero();
        integer expected_level;
        reg [AWIDTH:0] synced_rd;
        begin
            synced_rd = get_synced_rd_ptr();
            expected_level = calc_write_level(expected_wr_ptr, synced_rd);
            if (expected_level <= 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write level should be nonzero but expected_level=%0d", expected_level);
            end
            if (expected_level >= RAM_DEPTH) begin
                if (wfull !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] wfull should be 1 when write level >= RAM_DEPTH");
                end
            end else begin
                if (wfull !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] wfull should be 0 when write level < RAM_DEPTH");
                end
            end
            if (expected_level >= ALMOST_FULL_THRESH) begin
                if (walmost_full !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] walmost_full should be 1 when write level >= ALMOST_FULL_THRESH");
                end
            end else begin
                if (walmost_full !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] walmost_full should be 0 when write level < ALMOST_FULL_THRESH");
                end
            end
        end
    endtask

    // Task to check read domain level zero
    task automatic check_read_level_zero();
        integer expected_level;
        reg [AWIDTH:0] synced_wr;
        begin
            synced_wr = get_synced_wr_ptr();
            expected_level = calc_read_level(synced_wr, expected_rd_ptr);
            if (expected_level != 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Read level should be zero but expected_level=%0d", expected_level);
            end
            if (rempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] rempty should be 1 when read level is zero");
            end
            if (ralmost_empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] ralmost_empty should be 1 when read level is zero");
            end
        end
    endtask

    // Task to check read domain level nonzero
    task automatic check_read_level_nonzero();
        integer expected_level;
        reg [AWIDTH:0] synced_wr;
        begin
            synced_wr = get_synced_wr_ptr();
            expected_level = calc_read_level(synced_wr, expected_rd_ptr);
            if (expected_level <= 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Read level should be nonzero but expected_level=%0d", expected_level);
            end
            if (expected_level == 0) begin
                if (rempty !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] rempty should be 1 when read level is zero");
                end
            end else begin
                if (rempty !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] rempty should be 0 when read level > 0");
                end
            end
            if (expected_level <= ALMOST_EMPTY_THRESH) begin
                if (ralmost_empty !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] ralmost_empty should be 1 when read level <= ALMOST_EMPTY_THRESH");
                end
            end else begin
                if (ralmost_empty !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] ralmost_empty should be 0 when read level > ALMOST_EMPTY_THRESH");
                end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk = 1'b0;
        rclk = 1'b0;
        wen = 1'b0;
        ren = 1'b0;
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        write_count = 0;
        read_count = 0;

        // Initialize CDC pipelines to zero
        for (i = 0; i <= CDC_SYNC_STAGES; i = i + 1) begin
            rd_ptr_sync_pipeline[i] = 0;
            wr_ptr_sync_pipeline[i] = 0;
        end

        // Apply resets
        apply_write_reset();
        apply_read_reset();

        // Wait for synchronization after reset
        wait_for_sync();

        // Test scenario: write_level_zero (after reset)
        $display("Testing write_level_zero after reset...");
        check_write_level_zero();

        // Test scenario: read_level_zero (after reset)
        $display("Testing read_level_zero after reset...");
        check_read_level_zero();

        // Test scenario: write_level_nonzero (write some data)
        $display("Testing write_level_nonzero...");
        repeat(3) begin
            do_write();
            wait_for_sync();
            check_write_level_nonzero();
        end

        // Test scenario: read_level_nonzero (data available to read)
        $display("Testing read_level_nonzero...");
        check_read_level_nonzero();

        // Read one item and check levels
        do_read();
        wait_for_sync();
        check_write_level_nonzero();
        check_read_level_nonzero();

        // Read remaining items to get back to zero
        repeat(2) begin
            do_read();
            wait_for_sync();
        end

        // Test scenario: write_level_zero (after reading all)
        $display("Testing write_level_zero after reading all...");
        check_write_level_zero();

        // Test scenario: read_level_zero (after reading all)
        $display("Testing read_level_zero after reading all...");
        check_read_level_zero();

        // Test full condition
        $display("Testing full condition...");
        repeat(RAM_DEPTH) begin
            do_write();
            wait_for_sync();
        end
        check_write_level_nonzero();
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] wfull should be 1 when FIFO is full");
        end

        // Test almost full condition
        $display("Testing almost full condition...");
        do_read();
        wait_for_sync();
        check_write_level_nonzero();
        if (walmost_full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] walmost_full should be 1 when level >= ALMOST_FULL_THRESH");
        end

        // Test almost empty condition
        $display("Testing almost empty condition...");
        repeat(RAM_DEPTH - ALMOST_EMPTY_THRESH - 1) begin
            do_read();
            wait_for_sync();
        end
        check_read_level_nonzero();
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] ralmost_empty should be 1 when level <= ALMOST_EMPTY_THRESH");
        end

        // Read last items to empty
        repeat(ALMOST_EMPTY_THRESH) begin
            do_read();
            wait_for_sync();
        end
        check_read_level_zero();

        // Test write and read interleaved
        $display("Testing interleaved write and read...");
        repeat(2) begin
            do_write();
            wait_for_sync();
            check_write_level_nonzero();
            check_read_level_nonzero();
            do_read();
            wait_for_sync();
            check_write_level_zero();
            check_read_level_zero();
        end

        // Test multiple writes followed by multiple reads
        $display("Testing multiple writes followed by multiple reads...");
        repeat(4) begin
            do_write();
            wait_for_sync();
        end
        check_write_level_nonzero();
        check_read_level_nonzero();
        repeat(4) begin
            do_read();
            wait_for_sync();
        end
        check_write_level_zero();
        check_read_level_zero();

        $display("PASS: [REQ_FIFO_LEVELS]");
        $finish;
    end

endmodule
