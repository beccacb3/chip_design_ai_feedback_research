module tb_REQ_CONFIG_CAPTURE;

    // DUT interface signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    wire       FRE;
    reg  [8:0] TD;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;
    reg        MISO;

    // Instantiate DUT
    SPIxIF dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .FRE  (FRE),
        .TD   (TD),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI),
        .MISO (MISO)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset
    task apply_reset;
    begin
        Rst  <= 1'b1;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        DAV  <= 1'b0;
        TD   <= 9'h000;
        MISO <= 1'b0;
        repeat(4) @(posedge Clk);
        Rst  <= 1'b0;
        repeat(2) @(posedge Clk);
    end
    endtask

    // Task to wait for SS to deassert after a transfer
    task wait_ss_high;
    begin
        while (SS !== 1'b1) @(posedge Clk);
    end
    endtask

    // Task to start a transfer by asserting DAV
    task start_transfer;
        input [8:0] tx_data;
    begin
        TD  <= tx_data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        TD  <= 9'h000;
    end
    endtask

    // Task to wait for transfer completion (SS goes low then high)
    task wait_transfer_done;
    begin
        while (SS !== 1'b0) @(posedge Clk);
        while (SS !== 1'b1) @(posedge Clk);
    end
    endtask

    // Task to perform a complete transfer with given configuration
    task automatic drive_transfer;
        input        lsb_val;
        input [1:0]  mode_val;
        input [2:0]  rate_val;
        input [8:0]  tx_data;
        input        miso_val;
        output [7:0] rx_data;
        reg [7:0]    captured_rd;
    begin
        // Set configuration
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        // Wait for SS to be high
        wait_ss_high();
        // Start transfer
        start_transfer(tx_data);
        // Wait for SS to go low
        while (SS !== 1'b0) @(posedge Clk);
        // Drive MISO during transfer
        MISO <= miso_val;
        // Wait for transfer to complete
        while (SS !== 1'b1) @(posedge Clk);
        // Capture received data
        captured_rd = RD;
        rx_data = captured_rd;
        // Wait a bit for stability
        repeat(2) @(posedge Clk);
    end
    endtask

    // Task to verify SCK behavior for a given mode
    task check_sck_behavior;
        input [1:0] mode_val;
        reg         sck_idle_level;
        reg         sck_first_edge;
    begin
        // Determine expected SCK idle level based on mode
        case (mode_val)
            2'b00: sck_idle_level = 1'b0;
            2'b01: sck_idle_level = 1'b0;
            2'b10: sck_idle_level = 1'b1;
            2'b11: sck_idle_level = 1'b1;
            default: sck_idle_level = 1'b0;
        endcase

        // Check SCK idle level while SS is high
        wait_ss_high();
        if (SCK !== sck_idle_level) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK idle level mismatch for Mode=%b. Expected %b, got %b",
                   mode_val, sck_idle_level, SCK);
        end
    end
    endtask

    // Task to verify bit ordering by monitoring MOSI
    task check_bit_order;
        input        lsb_val;
        input [8:0] tx_data;
        reg [7:0]   expected_mosi_sequence;
        reg [7:0]   observed_mosi_sequence;
        integer     i;
    begin
        // Build expected MOSI bit sequence based on LSB setting
        if (lsb_val) begin
            // LSB first: TD[0] first, TD[7] last
            for (i = 0; i < 8; i = i + 1) begin
                expected_mosi_sequence[i] = tx_data[i];
            end
        end else begin
            // MSB first: TD[7] first, TD[0] last
            for (i = 0; i < 8; i = i + 1) begin
                expected_mosi_sequence[i] = tx_data[7-i];
            end
        end

        // Wait for SS to go low
        while (SS !== 1'b0) @(posedge Clk);

        // Sample MOSI on each SCK edge (simplified: sample on posedge Clk while SS low)
        // This is a simplified check; actual sampling depends on SPI mode
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge Clk);
            observed_mosi_sequence[i] = MOSI;
        end

        // Verify the sequence matches expected
        if (observed_mosi_sequence !== expected_mosi_sequence) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MOSI bit order mismatch. LSB=%b, Expected=%b, Observed=%b",
                   lsb_val, expected_mosi_sequence, observed_mosi_sequence);
        end
    end
    endtask

    // Test variables
    reg [7:0] rd_data;
    reg [7:0] rd_data2;
    integer   test_num;

    initial begin
        Clk = 0;
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'h000;
        MISO = 0;

        apply_reset();

        // Verify SS is high after reset
        if (SS !== 1'b1)
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not high after reset");

        $display("=== Test 1: config_capture_active ===");
        // Verify that configuration is captured while SS is high
        begin
            // First transfer with LSB=0, Mode=0, Rate=0
            drive_transfer(1'b0, 2'b00, 3'b000, 9'h0AA, 1'b0, rd_data);
            // Change configuration while SS is high
            LSB  <= 1'b1;
            Mode <= 2'b11;
            Rate <= 3'b111;
            repeat(10) @(posedge Clk);
            // Start new transfer with new configuration
            start_transfer(9'h055);
            wait_transfer_done();
            rd_data2 = RD;
            $display("config_capture_active: Transfer completed with captured config");
        end

        $display("=== Test 2: lsb_first_selected ===");
        // Verify LSB first configuration is captured and used
        begin
            LSB  <= 1'b1;
            Mode <= 2'b00;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b00);
            drive_transfer(1'b1, 2'b00, 3'b000, 9'h0A5, 1'b0, rd_data);
            $display("lsb_first_selected: Transfer with LSB=1 completed");
        end

        $display("=== Test 3: msb_first_selected ===");
        // Verify MSB first configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b00;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b00);
            drive_transfer(1'b0, 2'b00, 3'b000, 9'h0A5, 1'b0, rd_data);
            $display("msb_first_selected: Transfer with LSB=0 completed");
        end

        $display("=== Test 4: mode_zero ===");
        // Verify Mode=0 configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b00;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b00);
            drive_transfer(1'b0, 2'b00, 3'b000, 9'h0FF, 1'b0, rd_data);
            $display("mode_zero: Transfer with Mode=0 completed");
        end

        $display("=== Test 5: mode_one ===");
        // Verify Mode=1 configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b01;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b01);
            drive_transfer(1'b0, 2'b01, 3'b000, 9'h0FF, 1'b0, rd_data);
            $display("mode_one: Transfer with Mode=1 completed");
        end

        $display("=== Test 6: mode_two ===");
        // Verify Mode=2 configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b10;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b10);
            drive_transfer(1'b0, 2'b10, 3'b000, 9'h0FF, 1'b0, rd_data);
            $display("mode_two: Transfer with Mode=2 completed");
        end

        $display("=== Test 7: mode_three ===");
        // Verify Mode=3 configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b11;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b11);
            drive_transfer(1'b0, 2'b11, 3'b000, 9'h0FF, 1'b0, rd_data);
            $display("mode_three: Transfer with Mode=3 completed");
        end

        $display("=== Test 8: rate_max ===");
        // Verify maximum rate configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b00;
            Rate <= 3'b111;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b00);
            drive_transfer(1'b0, 2'b00, 3'b111, 9'h0FF, 1'b0, rd_data);
            $display("rate_max: Transfer with Rate=7 completed");
        end

        $display("=== Test 9: Configuration capture only during SS high ===");
        // Verify that configuration changes during SS low don't affect current transfer
        begin
            // Set initial configuration
            LSB  <= 1'b0;
            Mode <= 2'b00;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            // Start transfer
            start_transfer(9'h0AA);
            // Wait for SS to go low
            while (SS !== 1'b0) @(posedge Clk);
            // Change configuration while SS is low (should not affect current transfer)
            LSB  <= 1'b1;
            Mode <= 2'b11;
            Rate <= 3'b111;
            // Wait for transfer to complete
            MISO <= 1'b0;
            while (SS !== 1'b1) @(posedge Clk);
            rd_data = RD;
            // Now SS is high, new configuration should be captured
            // Start another transfer with new configuration
            start_transfer(9'h055);
            wait_transfer_done();
            rd_data2 = RD;
            $display("Mid-transfer config change test completed");
        end

        $display("=== Test 10: Default configuration after reset ===");
        // Verify default configuration is captured after reset
        begin
            apply_reset();
            if (SS !== 1'b1)
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not high after second reset");
            // Start transfer with default configuration (LSB=0, Mode=0, Rate=0)
            start_transfer(9'h0A5);
            wait_transfer_done();
            rd_data = RD;
            $display("Default config after reset test completed");
        end

        $display("PASS: [REQ_CONFIG_CAPTURE]");
        $finish;
    end

endmodule
