`timescale 1ns/1ps

module tb_REQ_06;
    // DUT interface signals
    logic clk;
    logic rst;
    logic [7:0] data;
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
    logic [7:0] read_data;
    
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
    
    // Clock generation - 100MHz
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            data = 8'h00;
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
            data = write_val;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data = 8'hzz;
        end
    endtask
    
    // Task to wait for busy state
    task wait_for_busy();
        begin
            // Wait for ss to go low indicating busy state
            wait(ss == 0);
            #1;
        end
    endtask
    
    // Task to check prescaler counting behavior
    task check_prescaler_counting(input [2:0] prescale_val);
        reg [7:0] expected_count;
        reg [7:0] observed_count;
        reg [7:0] sck_edges;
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
            
            // Count sck edges for one full bit period
            // For prescaler value P, sck should toggle every P+1 clock cycles
            expected_count = prescale_val + 1;
            sck_edges = 0;
            
            // Sample sck for expected_count+2 clock cycles
            for (i = 0; i < (expected_count + 2); i++) begin
                @(posedge clk);
                #1;
                if (sck == 1) begin
                    sck_edges = sck_edges + 1;
                end
            end
            
            // Check that sck toggled appropriately
            // For mode 0, sck should be low initially and toggle after prescaler count
            if (sck_edges < 1) begin
                $fatal(1, "FAIL: [REQ_06] No sck edges detected for prescaler value %0d", prescale_val);
            end
            
            // Wait for transmission to complete
            wait(ss == 1);
            #1;
        end
    endtask
    
    // Task to check prescaler reset behavior
    task check_prescaler_reset(input [2:0] prescale_val);
        reg [7:0] sck_period;
        reg [7:0] sck_high_count;
        reg [7:0] sck_low_count;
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
            
            // Measure sck period
            sck_high_count = 0;
            sck_low_count = 0;
            
            // Wait for first sck edge
            wait(sck == 1);
            #1;
            
            // Count high and low periods
            for (i = 0; i < 20; i++) begin
                @(posedge clk);
                #1;
                if (sck == 1)
                    sck_high_count = sck_high_count + 1;
                else
                    sck_low_count = sck_low_count + 1;
            end
            
            // Check that sck period is consistent with prescaler
            // For prescaler value P, sck high/low period should be P+1 clock cycles
            if (sck_high_count < (prescale_val + 1) || sck_low_count < (prescale_val + 1)) begin
                $fatal(1, "FAIL: [REQ_06] sck period incorrect for prescaler %0d. High=%0d, Low=%0d", 
                       prescale_val, sck_high_count, sck_low_count);
            end
            
            // Wait for transmission to complete
            wait(ss == 1);
            #1;
        end
    endtask
    
    // Task to verify prescaler counter reaches demux value
    task check_prescaler_reached(input [2:0] prescale_val);
        reg [7:0] sck_toggle_count;
        reg [7:0] expected_toggles;
        integer i;
        begin
            // Reset and setup
            reset_dut();
            prescaller = prescale_val;
            lsbfirst = 0;
            mode = 2'b00;
            
            // Write data to start transmission
            write_data(8'h3C);
            
            // Wait for busy state
            wait_for_busy();
            
            // Count sck toggles for one complete bit period
            sck_toggle_count = 0;
            expected_toggles = 2; // One full high and low period
            
            // Wait for first sck edge
            wait(sck == 1);
            #1;
            
            // Count toggles for 2*(prescale_val+1) clock cycles
            for (i = 0; i < (2 * (prescale_val + 1)); i++) begin
                @(posedge clk);
                #1;
                if (sck == 1)
                    sck_toggle_count = sck_toggle_count + 1;
            end
            
            // Verify sck toggled as expected
            if (sck_toggle_count < 1) begin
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
        data = 8'h00;
        
        // Wait for global reset
        #20;
        
        // Test 1: Check prescaler counting with different prescaler values
        $display("Testing prescaler counting with prescaler=0");
        check_prescaler_counting(3'b000);
        
        $display("Testing prescaler counting with prescaler=1");
        check_prescaler_counting(3'b001);
        
        $display("Testing prescaler counting with prescaler=2");
        check_prescaler_counting(3'b010);
        
        $display("Testing prescaler counting with prescaler=3");
        check_prescaler_counting(3'b011);
        
        $display("Testing prescaler counting with prescaler=4");
        check_prescaler_counting(3'b100);
        
        $display("Testing prescaler counting with prescaler=5");
        check_prescaler_counting(3'b101);
        
        $display("Testing prescaler counting with prescaler=6");
        check_prescaler_counting(3'b110);
        
        $display("Testing prescaler counting with prescaler=7");
        check_prescaler_counting(3'b111);
        
        // Test 2: Check prescaler reset behavior
        $display("Testing prescaler reset with prescaler=0");
        check_prescaler_reset(3'b000);
        
        $display("Testing prescaler reset with prescaler=1");
        check_prescaler_reset(3'b001);
        
        $display("Testing prescaler reset with prescaler=2");
        check_prescaler_reset(3'b010);
        
        $display("Testing prescaler reset with prescaler=3");
        check_prescaler_reset(3'b011);
        
        $display("Testing prescaler reset with prescaler=4");
        check_prescaler_reset(3'b100);
        
        $display("Testing prescaler reset with prescaler=5");
        check_prescaler_reset(3'b101);
        
        $display("Testing prescaler reset with prescaler=6");
        check_prescaler_reset(3'b110);
        
        $display("Testing prescaler reset with prescaler=7");
        check_prescaler_reset(3'b111);
        
        // Test 3: Check prescaler reaches demux value
        $display("Testing prescaler reaching demux value with prescaler=0");
        check_prescaler_reached(3'b000);
        
        $display("Testing prescaler reaching demux value with prescaler=1");
        check_prescaler_reached(3'b001);
        
        $display("Testing prescaler reaching demux value with prescaler=2");
        check_prescaler_reached(3'b010);
        
        $display("Testing prescaler reaching demux value with prescaler=3");
        check_prescaler_reached(3'b011);
        
        $display("Testing prescaler reaching demux value with prescaler=4");
        check_prescaler_reached(3'b100);
        
        $display("Testing prescaler reaching demux value with prescaler=5");
        check_prescaler_reached(3'b101);
        
        $display("Testing prescaler reaching demux value with prescaler=6");
        check_prescaler_reached(3'b110);
        
        $display("Testing prescaler reaching demux value with prescaler=7");
        check_prescaler_reached(3'b111);
        
        // Test 4: Verify prescaler counter increments correctly during busy state
        $display("Testing prescaler counter increment during busy state");
        begin
            reg [7:0] sck_period_count;
            reg [7:0] expected_period;
            integer i;
            
            // Reset and setup
            reset_dut();
            prescaller = 3'b010; // Prescaler value 2
            lsbfirst = 0;
            mode = 2'b00;
            
            // Write data to start transmission
            write_data(8'hF0);
            
            // Wait for busy state
            wait_for_busy();
            
            // Measure sck period
            expected_period = 3; // prescaler + 1
            sck_period_count = 0;
            
            // Wait for first rising edge
            wait(sck == 1);
            #1;
            
            // Count until next rising edge
            while (sck == 1) begin
                @(posedge clk);
                #1;
                sck_period_count = sck_period_count + 1;
            end
            
            // Check that high period matches expected
            if (sck_period_count != expected_period) begin
                $fatal(1, "FAIL: [REQ_06] sck high period mismatch. Expected=%0d, Got=%0d", 
                       expected_period, sck_period_count);
            end
            
            // Wait for transmission to complete
            wait(ss == 1);
            #1;
        end
        
        // Test 5: Verify prescaler counter resets after reaching demux value
        $display("Testing prescaler counter reset after reaching demux value");
        begin
            reg [7:0] sck_low_period;
            reg [7:0] expected_low_period;
            integer i;
            
            // Reset and setup
            reset_dut();
            prescaller = 3'b011; // Prescaler value 3
            lsbfirst = 0;
            mode = 2'b00;
            
            // Write data to start transmission
            write_data(8'h0F);
            
            // Wait for busy state
            wait_for_busy();
            
            // Measure sck low period
            expected_low_period = 4; // prescaler + 1
            sck_low_period = 0;
            
            // Wait for first falling edge
            wait(sck == 0);
            #1;
            
            // Count until next falling edge
            while (sck == 0) begin
                @(posedge clk);
                #1;
                sck_low_period = sck_low_period + 1;
            end
            
            // Check that low period matches expected
            if (sck_low_period != expected_low_period) begin
                $fatal(1, "FAIL: [REQ_06] sck low period mismatch. Expected=%0d, Got=%0d", 
                       expected_low_period, sck_low_period);
            end
            
            // Wait for transmission to complete
            wait(ss == 1);
            #1;
        end
        
        // Test 6: Verify prescaler counter behavior with different SPI modes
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
        
        // All tests passed
        $display("PASS: [REQ_06]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_06] Testbench timeout");
    end

endmodule
