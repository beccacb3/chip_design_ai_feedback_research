`timescale 1ns / 1ps

module tb_REQ_07;
    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // Testbench signals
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

    // Bidirectional data bus control
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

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

    // Track charreceived toggles
    logic prev_charreceived;
    logic charreceived_toggle;
    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            prev_charreceived <= 1'b0;
        else
            prev_charreceived <= charreceived;
    end
    assign charreceived_toggle = charreceived ^ prev_charreceived;

    // Task: Apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        miso <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        res_senderr <= 1'b0;
        repeat(4) @(posedge clk);
        rst <= 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task: Write data to DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) @(posedge clk);
        @(negedge clk);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(negedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task: Wait for transaction to complete (charreceived toggle)
    task automatic wait_transaction_done();
        // Wait for charreceived to toggle
        @(posedge charreceived_toggle);
        // Give some time for signals to settle
        repeat(2) @(posedge clk);
    endtask

    // Task: Read received data from DUT
    task automatic read_data(output logic [WORD_LEN-1:0] value);
        @(negedge clk);
        rd <= 1'b1;
        @(negedge clk);
        rd <= 1'b0;
        // Data is driven by DUT on the bus after rd
        // Sample on next posedge
        @(posedge clk);
        value = data;
    endtask

    // Task: Configure SPI parameters
    task automatic configure_spi(
        input logic [2:0] presc,
        input logic lsb,
        input logic [1:0] spi_mode
    );
        @(negedge clk);
        prescaller <= presc;
        lsbfirst <= lsb;
        mode <= spi_mode;
        @(posedge clk);
    endtask

    // Task: Drive MISO with a specific bit sequence
    // miso_data: byte to shift in
    // We need to drive miso synchronously with sck edges
    // This task runs in parallel, driving miso based on sck
    task automatic drive_miso_msb_first(
        input logic [WORD_LEN-1:0] miso_data,
        input logic [1:0] spi_mode
    );
        // Determine which sck edge to use based on mode
        // Mode 0: CPOL=0, CPHA=0 -> sample on rising, change on falling
        // Mode 1: CPOL=0, CPHA=1 -> sample on falling, change on rising
        // Mode 2: CPOL=1, CPHA=0 -> sample on falling, change on rising
        // Mode 3: CPOL=1, CPHA=1 -> sample on rising, change on falling
        //
        // MISO is driven by slave on the opposite edge of sampling
        // For MSB first, we shift out MSB first
        //
        // We'll drive miso on the appropriate edge after ss goes low
        // Wait for ss to go low
        @(negedge ss);
        
        // Now drive bits on appropriate sck edges
        for (int i = WORD_LEN-1; i >= 0; i--) begin
            case (spi_mode)
                2'b00: @(negedge sck); // Change on falling edge
                2'b01: @(posedge sck); // Change on rising edge
                2'b10: @(posedge sck); // Change on rising edge
                2'b11: @(negedge sck); // Change on falling edge
            endcase
            miso <= miso_data[i];
        end
        
        // Wait for ss to go high (transaction end)
        @(posedge ss);
        miso <= 1'b0;
    endtask

    // Task: Drive MISO with LSB first bit sequence
    task automatic drive_miso_lsb_first(
        input logic [WORD_LEN-1:0] miso_data,
        input logic [1:0] spi_mode
    );
        @(negedge ss);
        
        for (int i = 0; i < WORD_LEN; i++) begin
            case (spi_mode)
                2'b00: @(negedge sck);
                2'b01: @(posedge sck);
                2'b10: @(posedge sck);
                2'b11: @(negedge sck);
            endcase
            miso <= miso_data[i];
        end
        
        @(posedge ss);
        miso <= 1'b0;
    endtask

    // Task: Collect MOSI bits during transaction
    // Returns the collected byte
    task automatic collect_mosi_msb_first(
        input logic [1:0] spi_mode,
        output logic [WORD_LEN-1:0] mosi_byte
    );
        @(negedge ss);
        
        for (int i = WORD_LEN-1; i >= 0; i--) begin
            case (spi_mode)
                2'b00: @(posedge sck); // Sample on rising edge
                2'b01: @(negedge sck); // Sample on falling edge
                2'b10: @(negedge sck); // Sample on falling edge
                2'b11: @(posedge sck); // Sample on rising edge
            endcase
            mosi_byte[i] = mosi;
        end
        
        @(posedge ss);
    endtask

    // Task: Collect MOSI bits during transaction (LSB first)
    task automatic collect_mosi_lsb_first(
        input logic [1:0] spi_mode,
        output logic [WORD_LEN-1:0] mosi_byte
    );
        @(negedge ss);
        
        for (int i = 0; i < WORD_LEN; i++) begin
            case (spi_mode)
                2'b00: @(posedge sck);
                2'b01: @(negedge sck);
                2'b10: @(negedge sck);
                2'b11: @(posedge sck);
            endcase
            mosi_byte[i] = mosi;
        end
        
        @(posedge ss);
    endtask

    // Test scenario: MSB first, MISO driven with 0 pattern
    task automatic test_msb_shift_miso_0();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] mosi_captured;
        logic [WORD_LEN-1:0] miso_pattern;
        
        $display("Running test_msb_shift_miso_0");
        
        // Configure: prescaler=0 (fastest), MSB first, Mode 0
        configure_spi(3'd0, 1'b0, 2'b00);
        
        tx_data = 8'hA5; // 10100101
        miso_pattern = 8'h00; // All zeros on MISO
        
        // Fork: drive MISO and collect MOSI while DUT transmits
        fork
            begin
                drive_miso_msb_first(miso_pattern, 2'b00);
            end
            begin
                collect_mosi_msb_first(2'b00, mosi_captured);
            end
            begin
                // Write data to trigger transaction
                write_data(tx_data);
            end
        join
        
        // Wait for transaction to complete
        wait_transaction_done();
        
        // Read received data
        read_data(rx_data);
        
        // Check MOSI output matches transmitted data (MSB first)
        if (mosi_captured !== tx_data) begin
            $fatal(1, "FAIL: [REQ_07] msb_shift_miso_0: MOSI mismatch. Expected 0x%h, got 0x%h",
                   tx_data, mosi_captured);
        end
        
        // Check received data is all zeros (from MISO)
        if (rx_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_07] msb_shift_miso_0: Received data mismatch. Expected 0x00, got 0x%h",
                   rx_data);
        end
        
        $display("PASS: test_msb_shift_miso_0");
    endtask

    // Test scenario: MSB first, MISO driven with 1 pattern
    task automatic test_msb_shift_miso_1();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] mosi_captured;
        logic [WORD_LEN-1:0] miso_pattern;
        
        $display("Running test_msb_shift_miso_1");
        
        // Configure: prescaler=0, MSB first, Mode 0
        configure_spi(3'd0, 1'b0, 2'b00);
        
        tx_data = 8'h5A; // 01011010
        miso_pattern = 8'hFF; // All ones on MISO
        
        fork
            begin
                drive_miso_msb_first(miso_pattern, 2'b00);
            end
            begin
                collect_mosi_msb_first(2'b00, mosi_captured);
            end
            begin
                write_data(tx_data);
            end
        join
        
        wait_transaction_done();
        read_data(rx_data);
        
        if (mosi_captured !== tx_data) begin
            $fatal(1, "FAIL: [REQ_07] msb_shift_miso_1: MOSI mismatch. Expected 0x%h, got 0x%h",
                   tx_data, mosi_captured);
        end
        
        if (rx_data !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_07] msb_shift_miso_1: Received data mismatch. Expected 0xFF, got 0x%h",
                   rx_data);
        end
        
        $display("PASS: test_msb_shift_miso_1");
    endtask

    // Test scenario: LSB first, MISO driven with 0 pattern
    task automatic test_lsb_shift_miso_0();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] mosi_captured;
        logic [WORD_LEN-1:0] miso_pattern;
        
        $display("Running test_lsb_shift_miso_0");
        
        // Configure: prescaler=0, LSB first, Mode 0
        configure_spi(3'd0, 1'b1, 2'b00);
        
        tx_data = 8'hA5; // 10100101
        miso_pattern = 8'h00; // All zeros on MISO
        
        fork
            begin
                drive_miso_lsb_first(miso_pattern, 2'b00);
            end
            begin
                collect_mosi_lsb_first(2'b00, mosi_captured);
            end
            begin
                write_data(tx_data);
            end
        join
        
        wait_transaction_done();
        read_data(rx_data);
        
        // For LSB first, MOSI should be tx_data bits in reverse order
        // But the DUT shifts LSB first, so the captured order is LSB first
        // We captured in LSB-first order, so mosi_captured should equal tx_data
        if (mosi_captured !== tx_data) begin
            $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_0: MOSI mismatch. Expected 0x%h, got 0x%h",
                   tx_data, mosi_captured);
        end
        
        if (rx_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_0: Received data mismatch. Expected 0x00, got 0x%h",
                   rx_data);
        end
        
        $display("PASS: test_lsb_shift_miso_0");
    endtask

    // Test scenario: LSB first, MISO driven with 1 pattern
    task automatic test_lsb_shift_miso_1();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] mosi_captured;
        logic [WORD_LEN-1:0] miso_pattern;
        
        $display("Running test_lsb_shift_miso_1");
        
        // Configure: prescaler=0, LSB first, Mode 0
        configure_spi(3'd0, 1'b1, 2'b00);
        
        tx_data = 8'h5A; // 01011010
        miso_pattern = 8'hFF; // All ones on MISO
        
        fork
            begin
                drive_miso_lsb_first(miso_pattern, 2'b00);
            end
            begin
                collect_mosi_lsb_first(2'b00, mosi_captured);
            end
            begin
                write_data(tx_data);
            end
        join
        
        wait_transaction_done();
        read_data(rx_data);
        
        if (mosi_captured !== tx_data) begin
            $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_1: MOSI mismatch. Expected 0x%h, got 0x%h",
                   tx_data, mosi_captured);
        end
        
        if (rx_data !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_1: Received data mismatch. Expected 0xFF, got 0x%h",
                   rx_data);
        end
        
        $display("PASS: test_lsb_shift_miso_1");
    endtask

    // Additional test: Verify shifting with alternating MISO pattern
    task automatic test_shift_alternating_pattern();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] mosi_captured;
        logic [WORD_LEN-1:0] miso_pattern;
        
        $display("Running test_shift_alternating_pattern (MSB first, Mode 0)");
        
        configure_spi(3'd0, 1'b0, 2'b00);
        
        tx_data = 8'hAA; // 10101010
        miso_pattern = 8'h55; // 01010101 (alternating)
        
        fork
            begin
                drive_miso_msb_first(miso_pattern, 2'b00);
            end
            begin
                collect_mosi_msb_first(2'b00, mosi_captured);
            end
            begin
                write_data(tx_data);
            end
        join
        
        wait_transaction_done();
        read_data(rx_data);
        
        if (mosi_captured !== tx_data) begin
            $fatal(1, "FAIL: [REQ_07] test_shift_alternating_pattern: MOSI mismatch. Expected 0x%h, got 0x%h",
                   tx_data, mosi_captured);
        end
        
        if (rx_data !== miso_pattern) begin
            $fatal(1, "FAIL: [REQ_07] test_shift_alternating_pattern: Received data mismatch. Expected 0x%h, got 0x%h",
                   miso_pattern, rx_data);
        end
        
        $display("PASS: test_shift_alternating_pattern");
    endtask

    // Test with different SPI modes for MSB first
    task automatic test_msb_shift_modes();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] mosi_captured;
        logic [WORD_LEN-1:0] miso_pattern;
        
        // Test all 4 SPI modes
        for (int m = 0; m < 4; m++) begin
            $display("Running test_msb_shift_mode_%0d", m);
            
            configure_spi(3'd0, 1'b0, logic'([1:0]'(m)));
            
            tx_data = 8'hC3; // 11000011
            miso_pattern = 8'h3C; // 00111100
            
            fork
                begin
                    drive_miso_msb_first(miso_pattern, logic'([1:0]'(m)));
                end
                begin
                    collect_mosi_msb_first(logic'([1:0]'(m)), mosi_captured);
                end
                begin
                    write_data(tx_data);
                end
            join
            
            wait_transaction_done();
            read_data(rx_data);
            
            if (mosi_captured !== tx_data) begin
                $fatal(1, "FAIL: [REQ_07] test_msb_shift_mode_%0d: MOSI mismatch. Expected 0x%h, got 0x%h",
                       m, tx_data, mosi_captured);
            end
            
            if (rx_data !== miso_pattern) begin
                $fatal(1, "FAIL: [REQ_07] test_msb_shift_mode_%0d: Received data mismatch. Expected 0x%h, got 0x%h",
                       m, miso_pattern, rx_data);
            end
            
            $display("PASS: test_msb_shift_mode_%0d", m);
        end
    endtask

    // Test with different SPI modes for LSB first
    task automatic test_lsb_shift_modes();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] mosi_captured;
        logic [WORD_LEN-1:0] miso_pattern;
        
        for (int m = 0; m < 4; m++) begin
            $display("Running test_lsb_shift_mode_%0d", m);
            
            configure_spi(3'd0, 1'b1, logic'([1:0]'(m)));
            
            tx_data = 8'hC3; // 11000011
            miso_pattern = 8'h3C; // 00111100
            
            fork
                begin
                    drive_miso_lsb_first(miso_pattern, logic'([1:0]'(m)));
                end
                begin
                    collect_mosi_lsb_first(logic'([1:0]'(m)), mosi_captured);
                end
                begin
                    write_data(tx_data);
                end
            join
            
            wait_transaction_done();
            read_data(rx_data);
            
            if (mosi_captured !== tx_data) begin
                $fatal(1, "FAIL: [REQ_07] test_lsb_shift_mode_%0d: MOSI mismatch. Expected 0x%h, got 0x%h",
                       m, tx_data, mosi_captured);
            end
            
            if (rx_data !== miso_pattern) begin
                $fatal(1, "FAIL: [REQ_07] test_lsb_shift_mode_%0d: Received data mismatch. Expected 0x%h, got 0x%h",
                       m, miso_pattern, rx_data);
            end
            
            $display("PASS: test_lsb_shift_mode_%0d", m);
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        miso = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        res_senderr = 1'b0;
        
        // Apply reset
        apply_reset();
        
        // Run all test scenarios
        test_msb_shift_miso_0();
        test_msb_shift_miso_1();
        test_lsb_shift_miso_0();
        test_lsb_shift_miso_1();
        test_shift_alternating_pattern();
        test_msb_shift_modes();
        test_lsb_shift_modes();
        
        $display("PASS: [REQ_07]");
        $finish;
    end

endmodule
