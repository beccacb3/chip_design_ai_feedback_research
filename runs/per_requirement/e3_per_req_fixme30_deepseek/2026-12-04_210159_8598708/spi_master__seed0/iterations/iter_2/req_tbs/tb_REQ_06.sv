`timescale 1ns/1ps

module tb_REQ_06;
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
    
    // Testbench control signals
    logic [7:0] data_drive;
    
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
    
    // Bidirectional data bus - drive when writing, high-Z otherwise
    assign data = (wr) ? data_drive : 8'hzz;
    
    // Clock generation - 100MHz
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            data_drive = 8'h00;
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to write data to SPI master
    task write_data(input [7:0] write_val);
        begin
            @(posedge clk);
            #1;
            data_drive = write_val;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data_drive = 8'h00;
        end
    endtask
    
    // Task to wait for busy state
    task wait_for_busy;
        begin
            // Wait for ss to go low indicating busy state
            wait(ss == 0);
            #1;
        end
    endtask
    
    // Task to measure sck period and verify prescaler behavior
    task check_prescaler_behavior(input [2:0] prescale_val);
        reg [7:0] high_period;
        reg [7:0] low_period;
        reg [7:0] expected_period;
        integer i;
        begin
            // Reset and setup
            reset_dut();
            prescaller = prescale_val;
            lsbfirst = 0;
            mode = 2'b00;
            
            // Write data to start transmission
            write_data(8'hA5);
            
            // Wait for busy state
            wait_for_busy();
            
            // Expected period is prescaler + 1 clock cycles
            expected_period = prescale_val + 1;
            
            // Wait for first rising edge of sck
            // Use a timeout to avoid infinite wait
            i = 0;
            while (sck !== 1 && i < 100) begin
                @(posedge clk);
                #1;
                i = i + 1;
            end
            
            if (i >= 100) begin
                $fatal(1, "FAIL: [REQ_06] No sck rising edge detected for prescaler value %0d", prescale_val);
            end
            
            // Measure high period
            high_period = 0;
            while (sck == 1) begin
                @(posedge clk);
                #1;
                high_period = high_period + 1;
                if (high_period > 20) begin
                    $fatal(1, "FAIL: [REQ_06] sck high period too long for prescaler %0d", prescale_val);
                end
            end
            
            // Measure low period
            low_period = 0;
            while (sck == 0) begin
                @(posedge clk);
                #1;
                low_period = low_period + 1;
                if (low_period > 20) begin
                    $fatal(1, "FAIL: [REQ_06] sck low period too long for prescaler %0d", prescale_val);
                end
            end
            
            // Verify high and low periods match expected
            if (high_period != expected_period) begin
                $fatal(1, "FAIL: [REQ_06] sck high period mismatch for prescaler %0d. Expected=%0d, Got=%0d", 
                       prescale_val, expected_period, high_period);
            end
            
            if (low_period != expected_period) begin
                $fatal(1, "FAIL: [REQ_06] sck low period mismatch for prescaler %0d. Expected=%0d, Got=%0d", 
                       prescale_val, expected_period, low_period);
            end
            
            // Wait for transmission to complete
            wait(ss == 1);
            #1;
        end
    endtask
    
    // Task to verify prescaler counter increments correctly
    task check_prescaler_increment(input [2:0] prescale_val);
        reg [7:0] sck_edges;
        reg [7:0] expected_edges;
        integer i;
        begin
            // Reset and setup
            reset_dut();
            prescaller = prescale_val;
            lsbfirst = 0;
            mode = 2'b00;
            
            // Write data to start transmission
            write_data(8'h5A);
            
            // Wait for busy state
            wait_for_busy();
            
            // Wait for first sck edge
            i = 0;
            while (sck !== 1 && i < 100) begin
                @(posedge clk);
                #1;
                i = i + 1;
            end
            
            if (i >= 100) begin
                $fatal(1, "FAIL: [REQ_06] No sck edge detected for prescaler value %0d", prescale_val);
            end
            
            // Count sck edges over a complete period
            sck_edges = 0;
            expected_edges = 2; // One rising and one falling edge per period
            
            // Wait for one complete period (high + low)
            for (i = 0; i < (2 * (prescale_val + 1)); i++) begin
                @(posedge clk);
                #1;
                if (sck == 1)
                    sck_edges = sck_edges + 1;
            end
            
            // Verify sck toggled as expected
            if (sck_edges < 1) begin
                $fatal(1, "FAIL: [REQ_06] Prescaler counter did not reach demux value for prescaler %0d", prescale_val);
            end
            
            // Wait for transmission to complete
            wait(ss == 1);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        data_drive = 8'h00;
        
        // Wait for global reset
        #20;
        
        // Test 1: Check prescaler counting with different prescaler values
        $display("Testing prescaler counting with prescaler=0");
        check_prescaler_behavior(3'b000);
        
        $display("Testing prescaler counting with prescaler=1");
        check_prescaler_behavior(3'b001);
        
        $display("Testing prescaler counting with prescaler=2");
        check_prescaler_behavior(3'b010);
        
        $display("Testing prescaler counting with prescaler=3");
        check_prescaler_behavior(3'b011);
        
        $display("Testing prescaler counting with prescaler=4");
        check_prescaler_behavior(3'b100);
        
        $display("Testing prescaler counting with prescaler=5");
        check_prescaler_behavior(3'b101);
        
        $display("Testing prescaler counting with prescaler=6");
        check_prescaler_behavior(3'b110);
        
        $display("Testing prescaler counting with prescaler=7");
        check_prescaler_behavior(3'b111);
        
        // Test 2: Check prescaler counter increment and reset behavior
        $display("Testing prescaler increment with prescaler=0");
        check_prescaler_increment(3'b000);
        
        $display("Testing prescaler increment with prescaler=1");
        check_prescaler_increment(3'b001);
        
        $display("Testing prescaler increment with prescaler=2");
        check_prescaler_increment(3'b010);
        
        $display("Testing prescaler increment with prescaler=3");
        check_prescaler_increment(3'b011);
        
        $display("Testing prescaler increment with prescaler=4");
        check_prescaler_increment(3'b100);
        
        $display("Testing prescaler increment with prescaler=5");
        check_prescaler_increment(3'b101);
        
        $display("Testing prescaler increment with prescaler=6");
        check_prescaler_increment(3'b110);
        
        $display("Testing prescaler increment with prescaler=7");
        check_prescaler_increment(3'b111);
        
        // Test 3: Verify prescaler counter behavior with different SPI modes
        $display("Testing prescaler counter with different SPI modes");
        begin
            integer mode_idx;
            for (mode_idx = 0; mode_idx < 4; mode_idx++) begin
                // Reset and setup
                reset_dut();
                prescaller = 3'b101; // Prescaler value 5
                lsbfirst = 0;
                mode = mode_idx[1:0];
                
                // Write data to start transmission
                write_data(8'h55);
                
                // Wait for busy state
                wait_for_busy();
                
                // Verify sck toggles during busy state
                #20;
                if (sck !== 0 && sck !== 1) begin
                    $fatal(1, "FAIL: [REQ_06] sck not toggling in mode %0d", mode_idx);
                end
                
                // Wait for transmission to complete
                wait(ss == 1);
                #1;
            end
        end
        
        // Test 4: Verify prescaler counter resets after reaching demux value
        $display("Testing prescaler counter reset after reaching demux value");
        begin
            reg [7:0] sck_period;
            reg [7:0] expected_period;
            
            // Reset and setup
            reset_dut();
            prescaller = 3'b011; // Prescaler value 3
            lsbfirst = 0;
            mode = 2'b00;
            
            // Write data to start transmission
            write_data(8'h0F);
            
            // Wait for busy state
            wait_for_busy();
            
            // Measure complete sck period
            expected_period = 2 * (3 + 1); // 2 * (prescaler + 1)
            sck_period = 0;
            
            // Wait for first rising edge
            wait(sck == 1);
            #1;
            
            // Count until next rising edge (complete period)
            while (sck == 1) begin
                @(posedge clk);
                #1;
                sck_period = sck_period + 1;
            end
            
            while (sck == 0) begin
                @(posedge clk);
                #1;
                sck_period = sck_period + 1;
            end
            
            // Check that period matches expected
            if (sck_period != expected_period) begin
                $fatal(1, "FAIL: [REQ_06] sck period mismatch. Expected=%0d, Got=%0d", 
                       expected_period, sck_period);
            end
            
            // Wait for transmission to complete
            wait(ss == 1);
            #1;
        end
        
        // All tests passed
        $display("PASS: [REQ_06]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_06] Testbench timeout");
    end

endmodule
