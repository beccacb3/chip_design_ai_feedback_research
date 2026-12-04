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
    logic [7:0] received_data;
    integer i;
    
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
        @(negedge clk);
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
    
    // Task to verify SCK idle state and toggling for a given CPOL
    task check_sck_behavior(input logic cpol, input logic [7:0] tx_data);
        logic [7:0] rx_data;
        logic expected_idle;
        logic prev_sck;
        integer toggle_count;
        
        // Set expected idle state based on CPOL
        expected_idle = cpol;
        
        // Reset DUT
        reset_dut();
        
        // Configure for the given CPOL, MSB first
        mode = cpol ? 2'b10 : 2'b00;
        lsbfirst = 0;
        prescaller = 3'b001; // Divide by 2
        
        // Wait for mode to propagate through DUT
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);
        
        // Check idle SCK state
        if (sck !== expected_idle) begin
            $fatal(1, "FAIL: [REQ_11] SCK should be %0d in idle state for CPOL=%0d", expected_idle, cpol);
        end
        
        // Write test data
        write_data(tx_data);
        
        // Wait for transmission to start
        @(negedge clk);
        @(negedge clk);
        
        // Monitor SCK toggling during transmission
        toggle_count = 0;
        prev_sck = sck;
        
        // Sample SCK for enough cycles to cover 8-bit transmission
        for (i = 0; i < 40; i++) begin
            @(negedge clk);
            if (sck === 1'bz) begin
                $fatal(1, "FAIL: [REQ_11] SCK is high impedance during transmission");
            end
            if (sck !== prev_sck) begin
                toggle_count++;
                prev_sck = sck;
            end
        end
        
        // Verify SCK toggled at least 8 times for 8-bit transmission
        if (toggle_count < 8) begin
            $fatal(1, "FAIL: [REQ_11] SCK should toggle at least 8 times for 8-bit transmission, got %0d toggles", toggle_count);
        end
        
        // Wait for transmission to complete
        wait(charreceived == 1);
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);
        
        // Check SCK returns to idle state after transmission
        if (sck !== expected_idle) begin
            $fatal(1, "FAIL: [REQ_11] SCK should return to %0d after transmission for CPOL=%0d", expected_idle, cpol);
        end
        
        // Read received data
        read_data(rx_data);
        
        $display("CPOL=%0d test completed successfully", cpol);
    endtask
    
    // Task to verify SCK inversion between CPOL=0 and CPOL=1
    task verify_sck_inversion;
        logic [7:0] tx_data;
        logic [7:0] rx_data;
        logic sck_cpol0_idle, sck_cpol1_idle;
        logic sck_cpol0_active, sck_cpol1_active;
        
        $display("Verifying SCK inversion between CPOL=0 and CPOL=1");
        
        // Test CPOL=0
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'b001;
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);
        sck_cpol0_idle = sck;
        
        // Write data and capture SCK during transmission
        tx_data = 8'hAA;
        write_data(tx_data);
        @(negedge clk);
        @(negedge clk);
        sck_cpol0_active = sck;
        wait(charreceived == 1);
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);
        read_data(rx_data);
        
        // Test CPOL=1
        reset_dut();
        mode = 2'b10;
        lsbfirst = 0;
        prescaller = 3'b001;
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);
        sck_cpol1_idle = sck;
        
        // Write data and capture SCK during transmission
        tx_data = 8'hAA;
        write_data(tx_data);
        @(negedge clk);
        @(negedge clk);
        sck_cpol1_active = sck;
        wait(charreceived == 1);
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);
        read_data(rx_data);
        
        // Verify SCK is inverted between CPOL=0 and CPOL=1
        if (sck_cpol0_idle === sck_cpol1_idle) begin
            $fatal(1, "FAIL: [REQ_11] SCK idle state should be inverted between CPOL=0 and CPOL=1");
        end
        if (sck_cpol0_active === sck_cpol1_active) begin
            $fatal(1, "FAIL: [REQ_11] SCK active state should be inverted between CPOL=0 and CPOL=1");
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
        check_sck_behavior(0, 8'hA5);  // CPOL=0
        check_sck_behavior(1, 8'h5A);  // CPOL=1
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
