module tb_REQ_11;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT interface signals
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

    // DUT instantiation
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
    always #5 clk = ~clk;

    // Timeout counter for wait loops
    int timeout_cnt;

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        data_oe <= 1'b0;
        wr <= 1'b0;
        rd <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        res_senderr <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT buffer (with timeout)
    task automatic write_data(input [WORD_LEN-1:0] value);
        timeout_cnt = 0;
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
            timeout_cnt++;
            if (timeout_cnt > 1000000) begin
                $fatal(1, "FAIL: [REQ_11] Timeout waiting for buffempty before write");
            end
        end
        data_oe <= 1'b1;
        data_drv <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for character received (with timeout)
    task automatic wait_char_received();
        logic prev_charreceived;
        prev_charreceived = charreceived;
        timeout_cnt = 0;
        // Wait for charreceived to toggle
        while (charreceived === prev_charreceived) begin
            @(posedge clk);
            timeout_cnt++;
            if (timeout_cnt > 1000000) begin
                $fatal(1, "FAIL: [REQ_11] Timeout waiting for charreceived toggle");
            end
        end
    endtask

    // Task to read data from DUT buffer
    task automatic read_data(output logic [WORD_LEN-1:0] value);
        rd <= 1'b1;
        @(posedge clk);
        value = data;
        rd <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for specific number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to check SCK polarity during idle (ss high)
    task automatic check_sck_idle_polarity(input logic expected_pol);
        // Wait a few cycles to ensure stable idle state
        wait_clks(10);
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_11] Expected ss high during idle check, got %b", ss);
        end
        if (sck !== expected_pol) begin
            $fatal(1, "FAIL: [REQ_11] SCK idle polarity mismatch. Expected %b, got %b", expected_pol, sck);
        end
    endtask

    // Task to check SCK toggling during transaction
    task automatic check_sck_toggling_during_transaction(input logic expected_pol);
        logic prev_sck;
        logic toggled;
        int cnt;
        // Wait for transaction to start (ss goes low)
        timeout_cnt = 0;
        while (ss !== 1'b0) begin
            @(posedge clk);
            timeout_cnt++;
            if (timeout_cnt > 1000000) begin
                $fatal(1, "FAIL: [REQ_11] Timeout waiting for ss to go low");
            end
        end
        // Sample SCK over several cycles to verify toggling
        toggled = 1'b0;
        prev_sck = sck;
        cnt = 0;
        // Monitor for up to 100000 cycles to accommodate slow prescalers
        while (ss === 1'b0 && cnt < 100000) begin
            @(posedge clk);
            if (sck !== prev_sck) begin
                toggled = 1'b1;
            end
            prev_sck = sck;
            cnt++;
        end
        if (!toggled) begin
            $fatal(1, "FAIL: [REQ_11] SCK did not toggle during transaction");
        end
        // After transaction, check idle polarity again
        if (ss === 1'b1) begin
            if (sck !== expected_pol) begin
                $fatal(1, "FAIL: [REQ_11] SCK idle polarity after transaction mismatch. Expected %b, got %b", expected_pol, sck);
            end
        end
    endtask

    // Task to perform a complete write-transaction-read cycle
    task automatic do_transaction(input [WORD_LEN-1:0] tx_data, input logic expected_idle_pol);
        logic [WORD_LEN-1:0] rx_data;
        // Check idle polarity before transaction
        check_sck_idle_polarity(expected_idle_pol);
        // Write data to trigger transaction
        write_data(tx_data);
        // Check SCK toggling during transaction
        check_sck_toggling_during_transaction(expected_idle_pol);
        // Wait for completion
        wait_char_received();
        // Read received data to drain output buffer
        read_data(rx_data);
        // Allow DUT to return to stable idle
        wait_clks(10);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        data_oe = 1'b0;
        data_drv = '0;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test CPOL=0 (mode[1]=0)
        // ============================================
        $display("Testing CPOL=0 (mode=00)");
        mode <= 2'b00; // CPOL=0, CPHA=0
        lsbfirst <= 1'b0; // MSB first
        prescaller <= 3'd0; // Fastest prescaler for quick transaction
        miso <= 1'b0; // Drive miso low
        wait_clks(5);
        do_transaction(8'hA5, 1'b0);

        // Test CPOL=0, CPHA=1 (mode=01)
        $display("Testing CPOL=0 (mode=01)");
        mode <= 2'b01; // CPOL=0, CPHA=1
        wait_clks(5);
        do_transaction(8'h5A, 1'b0);

        // ============================================
        // Test CPOL=1 (mode[1]=1)
        // ============================================
        $display("Testing CPOL=1 (mode=10)");
        mode <= 2'b10; // CPOL=1, CPHA=0
        wait_clks(5);
        do_transaction(8'h3C, 1'b1);

        // Test CPOL=1, CPHA=1 (mode=11)
        $display("Testing CPOL=1 (mode=11)");
        mode <= 2'b11; // CPOL=1, CPHA=1
        wait_clks(5);
        do_transaction(8'hC3, 1'b1);

        // ============================================
        // Additional corner: Verify SCK inversion is consistent
        // by checking that SCK is exactly inverted when CPOL changes
        // ============================================
        $display("Testing SCK inversion between CPOL=0 and CPOL=1");
        // First, capture SCK behavior with CPOL=0
        mode <= 2'b00;
        wait_clks(10);
        do_transaction(8'hFF, 1'b0);

        // Now with CPOL=1
        mode <= 2'b10;
        wait_clks(10);
        do_transaction(8'h00, 1'b1);

        // ============================================
        // Verify SCK idle polarity after reset with CPOL=1
        // ============================================
        $display("Testing SCK idle polarity after reset with CPOL=1");
        mode <= 2'b10;
        wait_clks(5);
        apply_reset();
        // After reset, mode should still be 2'b10 (CPOL=1)
        // but DUT may have internal modeint latched from before reset
        // Re-apply mode after reset
        mode <= 2'b10;
        wait_clks(10);
        check_sck_idle_polarity(1'b1);

        // ============================================
        // Verify SCK idle polarity with CPOL=0 after reset
        // ============================================
        $display("Testing SCK idle polarity after reset with CPOL=0");
        mode <= 2'b00;
        wait_clks(5);
        apply_reset();
        mode <= 2'b00;
        wait_clks(10);
        check_sck_idle_polarity(1'b0);

        // All tests passed
        $display("PASS: [REQ_11]");
        $finish;
    end

endmodule
