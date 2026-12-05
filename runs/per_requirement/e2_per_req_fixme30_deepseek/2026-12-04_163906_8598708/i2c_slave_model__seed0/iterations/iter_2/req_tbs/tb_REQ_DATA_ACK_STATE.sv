`timescale 1ns/1ps

module tb_REQ_DATA_ACK_STATE;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Drive sda
    assign sda = sda_drive;
    
    // Test control
    logic [7:0] read_data;
    logic [7:0] expected_mem [0:3];
    
    // I2C timing
    localparam T_HALF = 10;
    
    // Tasks
    task wait_half_period;
        #T_HALF;
    endtask
    
    task send_start;
        begin
            sda_drive = 1'b1;
            #1;
            scl = 1;
            #1;
            sda_drive = 1'b0;
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    task send_stop;
        begin
            scl = 0;
            #1;
            sda_drive = 1'b0;
            #1;
            scl = 1;
            #1;
            sda_drive = 1'b1;
            #1;
            sda_drive = 1'bz;
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #1;
                scl = 1;
                #1;
                scl = 0;
                #1;
            end
            sda_drive = 1'bz; // Release bus for ACK
        end
    endtask
    
    task send_ack;
        begin
            sda_drive = 1'b0;
            #1;
            scl = 1;
            #1;
            scl = 0;
            #1;
            sda_drive = 1'bz;
        end
    endtask
    
    task send_nack;
        begin
            sda_drive = 1'b1;
            #1;
            scl = 1;
            #1;
            scl = 0;
            #1;
            sda_drive = 1'bz;
        end
    endtask
    
    task read_byte(output [7:0] data);
        integer i;
        begin
            data = 8'h00;
            for (i = 7; i >= 0; i--) begin
                #1;
                scl = 1;
                #1;
                data[i] = sda;
                scl = 0;
                #1;
            end
        end
    endtask
    
    task check_ack;
        begin
            #1;
            scl = 1;
            #1;
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected ACK from slave");
            end
            scl = 0;
            #1;
        end
    endtask
    
    task check_nack;
        begin
            #1;
            scl = 1;
            #1;
            if (sda !== 1) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected NACK from slave");
            end
            scl = 0;
            #1;
        end
    endtask
    
    // Test scenarios
    task test_read_continue;
        begin
            $display("Testing read_continue scenario...");
            
            // Initialize memory
            expected_mem[0] = 8'hA5;
            expected_mem[1] = 8'h5A;
            expected_mem[2] = 8'hFF;
            expected_mem[3] = 8'h00;
            
            // Write to memory first
            send_start();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack();
            send_byte(8'h00); // Memory address
            check_ack();
            send_byte(8'hA5); // Data
            check_ack();
            send_byte(8'h5A); // Data
            check_ack();
            send_byte(8'hFF); // Data
            check_ack();
            send_byte(8'h00); // Data
            check_ack();
            send_stop();
            
            // Read operation
            send_start();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack();
            send_byte(8'h00); // Memory address
            check_ack();
            
            // Read first byte
            read_byte(read_data);
            if (read_data !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch: expected 0xA5, got 0x%02h", read_data);
            end
            send_ack(); // Master ACK to continue
            
            // Read second byte
            read_byte(read_data);
            if (read_data !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch: expected 0x5A, got 0x%02h", read_data);
            end
            send_ack(); // Master ACK to continue
            
            // Read third byte
            read_byte(read_data);
            if (read_data !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch: expected 0xFF, got 0x%02h", read_data);
            end
            send_ack(); // Master ACK to continue
            
            // Read fourth byte
            read_byte(read_data);
            if (read_data !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch: expected 0x00, got 0x%02h", read_data);
            end
            send_nack(); // Master NACK to stop
            
            send_stop();
            $display("read_continue scenario passed");
        end
    endtask
    
    task test_read_stop;
        begin
            $display("Testing read_stop scenario...");
            
            // Read operation with NACK after first byte
            send_start();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack();
            send_byte(8'h00); // Memory address
            check_ack();
            
            // Read first byte
            read_byte(read_data);
            if (read_data !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch: expected 0xA5, got 0x%02h", read_data);
            end
            send_nack(); // Master NACK to stop
            
            send_stop();
            $display("read_stop scenario passed");
        end
    endtask
    
    task test_write_continue;
        begin
            $display("Testing write_continue scenario...");
            
            // Write operation
            send_start();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack();
            send_byte(8'h01); // Memory address
            check_ack();
            
            // Write multiple bytes
            send_byte(8'h11);
            check_ack();
            send_byte(8'h22);
            check_ack();
            send_byte(8'h33);
            check_ack();
            
            send_stop();
            
            // Verify memory contents
            send_start();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack();
            send_byte(8'h01); // Memory address
            check_ack();
            
            read_byte(read_data);
            if (read_data !== 8'h11) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Write data mismatch at addr 0x01: expected 0x11, got 0x%02h", read_data);
            end
            send_ack();
            
            read_byte(read_data);
            if (read_data !== 8'h22) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Write data mismatch at addr 0x02: expected 0x22, got 0x%02h", read_data);
            end
            send_ack();
            
            read_byte(read_data);
            if (read_data !== 8'h33) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Write data mismatch at addr 0x03: expected 0x33, got 0x%02h", read_data);
            end
            send_nack();
            
            send_stop();
            $display("write_continue scenario passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'bz;
        #10;
        
        // Run test scenarios
        test_read_continue();
        #10;
        test_read_stop();
        #10;
        test_write_continue();
        #10;
        
        $display("PASS: [REQ_DATA_ACK_STATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test timeout");
    end

endmodule
