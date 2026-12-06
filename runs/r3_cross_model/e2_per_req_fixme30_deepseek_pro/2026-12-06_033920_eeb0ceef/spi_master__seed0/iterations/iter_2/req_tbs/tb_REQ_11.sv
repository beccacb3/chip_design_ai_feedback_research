module tb_REQ_11;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drv;
    logic data_oe;
    assign data = data_oe ? data_drv : {WORD_LEN{1'bz}};

    // Instantiate DUT
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation: 100MHz (10ns period)
    initial clk = 0;
    always #5 clk = ~clk;

    // Test control variables
    integer test_num;
    integer timeout_cnt;
    logic prev_charreceived;
    logic sck_prev;
    logic sck_curr;
    logic first_edge_rising;
    logic first_edge_falling;
    logic first_edge_detected;
    integer edge_count;
    logic ss_low_detected;
    integer ss_timeout_cnt;
    logic done;

    // Task: Apply reset and initialize all inputs
    task automatic apply_reset;
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drv = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task: Write data to DUT buffer when buffempty is asserted
    task automatic write_data(input logic [WORD_LEN-1:0] value);
        integer wait_cnt;
        wait_cnt = 0;
        // Wait for buffempty to be asserted
        while (buffempty !== 1'b1 && wait_cnt < 1000) begin
            @(posedge clk);
            wait_cnt = wait_cnt + 1;
        end
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_11] Timeout waiting for buffempty before write");
        end
        // Drive data and wr before posedge clk for proper setup
        @(negedge clk);
        data_oe = 1;
        data_drv = value;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_oe = 0;
        @(posedge clk);
    endtask

    // Task: Wait for transaction to complete (charreceived toggles)
    task automatic wait_transaction_done;
        timeout_cnt = 0;
        done = 0;
        while (!done && timeout_cnt < 50000) begin
            @(posedge clk);
            if (charreceived != prev_charreceived)
                done = 1;
            timeout_cnt = timeout_cnt + 1;
        end
        if (!done) begin
            $fatal(1, "FAIL: [REQ_11] Timeout waiting for transaction completion");
        end
    endtask

    // Task: Verify SCK idle polarity
    task automatic check_sck_idle_polarity(input logic expected_pol);
        // Wait a few cycles for SCK to settle
        repeat(5) @(posedge clk);
        if (sck !== expected_pol) begin
            $fatal(1, "FAIL: [REQ_11] SCK idle polarity mismatch. Expected %b, got %b", expected_pol, sck);
        end
    endtask

    // Task: Monitor SCK during transaction and verify first edge polarity
    task automatic monitor_sck_during_transaction(input logic expected_cpol);
        edge_count = 0;
        first_edge_detected = 0;
        first_edge_rising = 0;
        first_edge_falling = 0;

        // Wait for SS to go low (transaction start)
        ss_low_detected = 0;
        ss_timeout_cnt = 0;
        while (!ss_low_detected && ss_timeout_cnt < 5000) begin
            @(posedge clk);
            if (ss == 1'b0)
                ss_low_detected = 1;
            ss_timeout_cnt = ss_timeout_cnt + 1;
        end
        if (!ss_low_detected) begin
            $fatal(1, "FAIL: [REQ_11] SS did not go low during transaction");
        end

        // Monitor SCK while SS is low
        sck_prev = sck;
        done = 0;
        while (!done) begin
            @(posedge clk);
            sck_curr = sck;
            if (sck_curr != sck_prev) begin
                edge_count = edge_count + 1;
                if (!first_edge_detected) begin
                    first_edge_detected = 1;
                    if (sck_curr == 1'b1)
                        first_edge_rising = 1;
                    else
                        first_edge_falling = 1;
                end
            end
            sck_prev = sck_curr;
            // Exit when SS goes high or too many edges
            if (ss == 1'b1 || edge_count > 20)
                done = 1;
        end

        // Verify SCK toggled
        if (edge_count < 2) begin
            $fatal(1, "FAIL: [REQ_11] SCK did not toggle during transaction (edges: %0d)", edge_count);
        end

        // Verify first edge matches CPOL
        if (expected_cpol == 1'b0) begin
            // CPOL=0: idle low, first edge should be rising
            if (!first_edge_rising) begin
                $fatal(1, "FAIL: [REQ_11] CPOL=0: Expected first SCK edge to be rising, got falling");
            end
        end else begin
            // CPOL=1: idle high, first edge should be falling
            if (!first_edge_falling) begin
                $fatal(1, "FAIL: [REQ_11] CPOL=1: Expected first SCK edge to be falling, got rising");
            end
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_11 testbench: SCK polarity verification");

        // Initialize
        apply_reset();

        // ============================================
        // Test 1: CPOL=0 (mode[1]=0)
        // ============================================
        $display("Test 1: CPOL=0 (mode = 2'b00, CPHA=0)");
        mode = 2'b00; // CPOL=0, CPHA=0
        prescaller = 3'b000; // Fastest clock
        lsbfirst = 0; // MSB first
        miso = 1'b0;

        // Check idle polarity after reset
        check_sck_idle_polarity(1'b0);

        // Capture charreceived state before transaction
        prev_charreceived = charreceived;

        // Start a transaction
        write_data(8'hA5);
        // Monitor SCK during transaction
        monitor_sck_during_transaction(1'b0);
        wait_transaction_done();

        // Check idle polarity after transaction
        check_sck_idle_polarity(1'b0);

        $display("Test 1 PASSED");

        // ============================================
        // Test 2: CPOL=1 (mode[1]=1)
        // ============================================
        $display("Test 2: CPOL=1 (mode = 2'b10, CPHA=0)");
        apply_reset();
        mode = 2'b10; // CPOL=1, CPHA=0
        prescaller = 3'b000;
        lsbfirst = 0;
        miso = 1'b0;

        // Check idle polarity after reset with CPOL=1
        check_sck_idle_polarity(1'b1);

        // Capture charreceived state before transaction
        prev_charreceived = charreceived;

        // Start a transaction
        write_data(8'h5A);
        // Monitor SCK during transaction
        monitor_sck_during_transaction(1'b1);
        wait_transaction_done();

        // Check idle polarity after transaction
        check_sck_idle_polarity(1'b1);

        $display("Test 2 PASSED");

        // ============================================
        // Test 3: CPOL=0 with CPHA=1 (mode=2'b01)
        // ============================================
        $display("Test 3: CPOL=0, CPHA=1 (mode = 2'b01)");
        apply_reset();
        mode = 2'b01; // CPOL=0, CPHA=1
        prescaller = 3'b000;
        lsbfirst = 0;
        miso = 1'b0;

        check_sck_idle_polarity(1'b0);

        prev_charreceived = charreceived;
        write_data(8'h33);
        monitor_sck_during_transaction(1'b0);
        wait_transaction_done();
        check_sck_idle_polarity(1'b0);

        $display("Test 3 PASSED");

        // ============================================
        // Test 4: CPOL=1 with CPHA=1 (mode=2'b11)
        // ============================================
        $display("Test 4: CPOL=1, CPHA=1 (mode = 2'b11)");
        apply_reset();
        mode = 2'b11; // CPOL=1, CPHA=1
        prescaller = 3'b000;
        lsbfirst = 0;
        miso = 1'b0;

        check_sck_idle_polarity(1'b1);

        prev_charreceived = charreceived;
        write_data(8'hCC);
        monitor_sck_during_transaction(1'b1);
        wait_transaction_done();
        check_sck_idle_polarity(1'b1);

        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Verify SCK inversion with prescaler
        // ============================================
        $display("Test 5: CPOL=0 and CPOL=1 with prescaler=3'b001");
        apply_reset();

        // CPOL=0 with prescaler
        mode = 2'b00;
        prescaller = 3'b001;
        check_sck_idle_polarity(1'b0);

        prev_charreceived = charreceived;
        write_data(8'h0F);
        monitor_sck_during_transaction(1'b0);
        wait_transaction_done();
        check_sck_idle_polarity(1'b0);

        // CPOL=1 with prescaler
        apply_reset();
        mode = 2'b10;
        prescaller = 3'b001;
        check_sck_idle_polarity(1'b1);

        prev_charreceived = charreceived;
        write_data(8'hF0);
        monitor_sck_during_transaction(1'b1);
        wait_transaction_done();
        check_sck_idle_polarity(1'b1);

        $display("Test 5 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_11]");
        $finish;
    end

endmodule
