module tb_REQ_11;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Testbench signals
    logic [7:0] data_drive;
    logic [7:0] data_sample;
    logic [7:0] test_data;
    logic expected_sck;
    logic [7:0] expected_mosi;
    logic [7:0] received_data;
    integer bit_count;
    integer error_count;
    
    // Bidirectional data bus handling
    assign data = (wr) ? data_drive : 8'hzz;
    assign data_sample = data;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // DUT instantiation
    spi_master dut (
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
    
    // Task to reset DUT
    task reset_dut;
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        @(negedge clk);
        data_drive = write_val;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_drive = 8'h00;
    endtask
    
    // Task to read data from DUT
    task read_data(output [7:0] read_val);
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        read_val = data_sample;
    endtask
    
    // Task to check SCK behavior for CPOL=0
    task check_cpol_zero;
        logic [7:0] tx_data;
        logic [7:0] rx_data;
        integer i;
        
        $display("Testing CPOL=0 (mode=2'b00)");
        
        // Reset DUT
        reset_dut();
        
        // Configure for CPOL=0, MSB first
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'b001; // Divide by 2
        
        // Wait for reset to settle
        @(negedge clk);
        
        // Check initial SCK state (should be 0 for CPOL=0)
        if (sck !== 0) begin
            $fatal(1, "FAIL: [REQ_11] SCK should be 0 in idle state for CPOL=0");
        end
        
        // Write test data
        tx_data = 8'hA5;
        write_data(tx_data);
        
        // Wait for transmission to start
        @(negedge clk);
        @(negedge clk);
        
        // Check SCK during transmission
        // For CPOL=0, SCK should idle low and toggle
        for (i = 0; i < 16; i++) begin
            @(negedge clk);
            // SCK should be toggling (not constant)
            if (sck === 1'bz) begin
                $fatal(1, "FAIL: [REQ_11] SCK is high impedance during transmission");
            end
        end
        
        // Wait for transmission to complete
        wait(charreceived == 1);
        @(negedge clk);
        
        // Check SCK returns to 0 after transmission
        if (sck !== 0) begin
            $fatal(1, "FAIL: [REQ_11] SCK should return to 0 after transmission for CPOL=0");
        end
        
        // Read received data
        read_data(rx_data);
        
        $display("CPOL=0 test completed successfully");
    endtask
    
    // Task to check SCK behavior for CPOL=1
    task check_cpol_one;
        logic [7:0] tx_data;
        logic [7:0] rx_data;
        integer i;
        
        $display("Testing CPOL=1 (mode=2'b10)");
        
        // Reset DUT
        reset_dut();
        
        // Configure for CPOL=1, MSB first
        mode = 2'b10;
        lsbfirst = 0;
        prescaller = 3'b001; // Divide by 2
        
        // Wait for reset to settle
        @(negedge clk);
        
        // Check initial SCK state (should be 1 for CPOL=1)
        if (sck !== 1) begin
            $fatal(1, "FAIL: [REQ_11] SCK should be 1 in idle state for CPOL=1");
        end
        
        // Write test data
        tx_data = 8'h5A;
        write_data(tx_data);
        
        // Wait for transmission to start
        @(negedge clk);
        @(negedge clk);
        
        // Check SCK during transmission
        // For CPOL=1, SCK should idle high and toggle
        for (i = 0; i < 16; i++) begin
            @(negedge clk);
            // SCK should be toggling (not constant)
            if (sck === 1'bz) begin
                $fatal(1, "FAIL: [REQ_11] SCK is high impedance during transmission");
            end
        end
        
        // Wait for transmission to complete
        wait(charreceived == 1);
        @(negedge clk);
        
        // Check SCK returns to 1 after transmission
        if (sck !== 1) begin
            $fatal(1, "FAIL: [REQ_11] SCK should return to 1 after transmission for CPOL=1");
        end
        
        // Read received data
        read_data(rx_data);
        
        $display("CPOL=1 test completed successfully");
    endtask
    
    // Task to verify SCK toggling pattern for CPOL=0
    task verify_sck_pattern_cpol0;
        logic [7:0] tx_data;
        logic [7:0] rx_data;
        logic prev_sck;
        integer toggle_count;
        integer i;
        
        $display("Verifying SCK toggling pattern for CPOL=0");
        
        // Reset DUT
        reset_dut();
        
        // Configure for CPOL=0, MSB first
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'b010; // Divide by 4 for slower clock
        
        // Write test data
        tx_data = 8'hFF;
        write_data(tx_data);
        
        // Wait for transmission to start
        @(negedge clk);
        @(negedge clk);
        
        // Monitor SCK toggling
        toggle_count = 0;
        prev_sck = sck;
        
        // Sample SCK for several clock cycles
        for (i = 0; i < 40; i++) begin
            @(negedge clk);
            if (sck !== prev_sck) begin
                toggle_count++;
                prev_sck = sck;
            end
        end
        
        // Verify SCK toggled at least once (should toggle multiple times for 8 bits)
        if (toggle_count < 8) begin
            $fatal(1, "FAIL: [REQ_11] SCK should toggle at least 8 times for 8-bit transmission, got %0d toggles", toggle_count);
        end
        
        // Wait for transmission to complete
        wait(charreceived == 1);
        @(negedge clk);
        
        // Read received data
        read_data(rx_data);
        
        $display("SCK toggling pattern verified for CPOL=0");
    endtask
    
    // Task to verify SCK toggling pattern for CPOL=1
    task verify_sck_pattern_cpol1;
        logic [7:0] tx_data;
        logic [7:0] rx_data;
        logic prev_sck;
        integer toggle_count;
        integer i;
        
        $display("Verifying SCK toggling pattern for CPOL=1");
        
        // Reset DUT
        reset_dut();
        
        // Configure for CPOL=1, MSB first
        mode = 2'b10;
        lsbfirst = 0;
        prescaller = 3'b010; // Divide by 4 for slower clock
        
        // Write test data
        tx_data = 8'hFF;
        write_data(tx_data);
        
        // Wait for transmission to start
        @(negedge clk);
        @(negedge clk);
        
        // Monitor SCK toggling
        toggle_count = 0;
        prev_sck = sck;
        
        // Sample SCK for several clock cycles
        for (i = 0; i < 40; i++) begin
            @(negedge clk);
            if (sck !== prev_sck) begin
                toggle_count++;
                prev_sck = sck;
            end
        end
        
        // Verify SCK toggled at least once (should toggle multiple times for 8 bits)
        if (toggle_count < 8) begin
            $fatal(1, "FAIL: [REQ_11] SCK should toggle at least 8 times for 8-bit transmission, got %0d toggles", toggle_count);
        end
        
        // Wait for transmission to complete
        wait(charreceived == 1);
        @(negedge clk);
        
        // Read received data
        read_data(rx_data);
        
        $display("SCK toggling pattern verified for CPOL=1");
    endtask
    
    // Task to verify SCK inversion between CPOL=0 and CPOL=1
    task verify_sck_inversion;
        logic [7:0] tx_data;
        logic [7:0] rx_data;
        logic sck_cpol0, sck_cpol1;
        integer i;
        
        $display("Verifying SCK inversion between CPOL=0 and CPOL=1");
        
        // Test CPOL=0
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'b001;
        @(negedge clk);
        sck_cpol0 = sck;
        
        // Write data and capture SCK during transmission
        tx_data = 8'hAA;
        write_data(tx_data);
        @(negedge clk);
        @(negedge clk);
        sck_cpol0 = sck;
        wait(charreceived == 1);
        @(negedge clk);
        read_data(rx_data);
        
        // Test CPOL=1
        reset_dut();
        mode = 2'b10;
        lsbfirst = 0;
        prescaller = 3'b001;
        @(negedge clk);
        sck_cpol1 = sck;
        
        // Write data and capture SCK during transmission
        tx_data = 8'hAA;
        write_data(tx_data);
        @(negedge clk);
        @(negedge clk);
        sck_cpol1 = sck;
        wait(charreceived == 1);
        @(negedge clk);
        read_data(rx_data);
        
        // Verify SCK is inverted between CPOL=0 and CPOL=1
        if (sck_cpol0 === sck_cpol1) begin
            $fatal(1, "FAIL: [REQ_11] SCK should be inverted between CPOL=0 and CPOL=1");
        end
        
        $display("SCK inversion verified between CPOL=0 and CPOL=1");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        rst = 0;
        data_drive = 8'h00;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        
        // Run tests
        check_cpol_zero();
        check_cpol_one();
        verify_sck_pattern_cpol0();
        verify_sck_pattern_cpol1();
        verify_sck_inversion();
        
        // All tests passed
        $display("PASS: [REQ_11]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_11] Testbench timeout - simulation did not complete");
    end
    
endmodule
