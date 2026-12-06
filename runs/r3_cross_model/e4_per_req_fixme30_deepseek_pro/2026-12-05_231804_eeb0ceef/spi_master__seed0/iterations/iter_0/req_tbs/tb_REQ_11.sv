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

    // Task to write data to DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        data_oe <= 1'b1;
        data_drv <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for character received
    task automatic wait_char_received();
        logic prev_charreceived;
        prev_charreceived = charreceived;
        // Wait for charreceived to toggle
        while (charreceived === prev_charreceived) begin
            @(posedge clk);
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
        wait_clks(5);
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_11] Expected ss high during idle check");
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
        while (ss !== 1'b0) begin
            @(posedge clk);
        end
        // Sample SCK over several cycles to verify toggling
        toggled = 1'b0;
        prev_sck = sck;
        cnt = 0;
        // Monitor for up to 200 cycles (should be enough for one byte)
        while (ss === 1'b0 && cnt < 200) begin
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
        prescaller <= 3'd1; // Some prescaler value
        miso <= 1'b0; // Drive miso low

        // Check idle SCK polarity (should be 0)
        check_sck_idle_polarity(1'b0);

        // Write data to trigger transaction
        write_data(8'hA5);
        // Check SCK toggling during transaction
        check_sck_toggling_during_transaction(1'b0);
        // Wait for completion
        wait_char_received();

        // Test CPOL=0, CPHA=1 (mode=01)
        $display("Testing CPOL=0 (mode=01)");
        mode <= 2'b01; // CPOL=0, CPHA=1
        check_sck_idle_polarity(1'b0);
        write_data(8'h5A);
        check_sck_toggling_during_transaction(1'b0);
        wait_char_received();

        // ============================================
        // Test CPOL=1 (mode[1]=1)
        // ============================================
        $display("Testing CPOL=1 (mode=10)");
        mode <= 2'b10; // CPOL=1, CPHA=0
        check_sck_idle_polarity(1'b1);
        write_data(8'h3C);
        check_sck_toggling_during_transaction(1'b1);
        wait_char_received();

        // Test CPOL=1, CPHA=1 (mode=11)
        $display("Testing CPOL=1 (mode=11)");
        mode <= 2'b11; // CPOL=1, CPHA=1
        check_sck_idle_polarity(1'b1);
        write_data(8'hC3);
        check_sck_toggling_during_transaction(1'b1);
        wait_char_received();

        // ============================================
        // Additional corner: Verify SCK inversion is consistent
        // by checking that SCK is exactly inverted when CPOL changes
        // ============================================
        $display("Testing SCK inversion between CPOL=0 and CPOL=1");
        // First, capture SCK behavior with CPOL=0
        mode <= 2'b00;
        wait_clks(10);
        // Trigger transaction and capture SCK waveform pattern
        write_data(8'hFF);
        // Wait for ss to go low
        while (ss !== 1'b0) @(posedge clk);
        // Sample SCK at posedge clk for a few cycles
        // We'll just verify that SCK toggles and idle is correct
        check_sck_toggling_during_transaction(1'b0);
        wait_char_received();

        // Now with CPOL=1
        mode <= 2'b10;
        wait_clks(10);
        write_data(8'h00);
        check_sck_toggling_during_transaction(1'b1);
        wait_char_received();

        // All tests passed
        $display("PASS: [REQ_11]");
        $finish;
    end

endmodule
